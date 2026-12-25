import Foundation
import ServiceManagement

public enum LoginItemStatus: String, Equatable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound
    case unavailable

    public var isEnabled: Bool {
        self == .enabled
    }

    public var displayLabel: String {
        switch self {
        case .enabled:
            return "enabled"
        case .notRegistered, .notFound:
            return "not registered"
        case .requiresApproval:
            return "requires approval in System Settings"
        case .unavailable:
            return "unavailable"
        }
    }
}

public enum LaunchAgentManager {
    public static let label = OpenHereConstants.appBundleID
    public static let helperFlag = "--login-item"

    // MARK: - Legacy LaunchAgent cleanup (migrated from v0.2.4)

    public static func plistURL(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> URL {
        homeDirectory
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
            .appendingPathComponent("\(label).plist")
    }

    public static func hasLegacyPlist(plistURL: URL = LaunchAgentManager.plistURL()) -> Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    public static func removeLegacyPlist(plistURL: URL = LaunchAgentManager.plistURL()) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: plistURL.path) {
            try fm.removeItem(at: plistURL)
        }
    }

    // MARK: - App path resolution

    public static var isRunningInsideMainAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app" &&
            Bundle.main.bundleIdentifier == OpenHereConstants.appBundleID
    }

    public static func defaultAppPath(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> String {
        homeDirectory.appendingPathComponent("Applications/OpenHere.app").path
    }

    public static func resolveAppPath(
        preferredPath: String? = nil,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> String {
        if let preferredPath, !preferredPath.isEmpty {
            return preferredPath
        }
        if isRunningInsideMainAppBundle {
            return Bundle.main.bundleURL.path
        }
        let installed = defaultAppPath(homeDirectory: homeDirectory)
        if FileManager.default.fileExists(atPath: installed) {
            return installed
        }
        if FileManager.default.fileExists(atPath: "/Applications/OpenHere.app") {
            return "/Applications/OpenHere.app"
        }
        return installed
    }

    public static func appExecutablePath(
        preferredPath: String? = nil,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> String {
        let appPath = resolveAppPath(preferredPath: preferredPath, homeDirectory: homeDirectory)
        return (appPath as NSString).appendingPathComponent("Contents/MacOS/OpenHere")
    }

    // MARK: - Native Login Item (SMAppService.mainApp)

    private static func mapStatus(_ status: SMAppService.Status) -> LoginItemStatus {
        switch status {
        case .enabled:
            return .enabled
        case .notRegistered:
            return .notRegistered
        case .requiresApproval:
            return .requiresApproval
        case .notFound:
            return .notFound
        @unknown default:
            return .unavailable
        }
    }

    public static func currentStatus(appPath: String? = nil) -> LoginItemStatus {
        if isRunningInsideMainAppBundle {
            return mapStatus(SMAppService.mainApp.status)
        }
        let executable = appExecutablePath(preferredPath: appPath)
        guard FileManager.default.isExecutableFile(atPath: executable) else {
            return .unavailable
        }
        let result = runHelper(executable: executable, command: "status")
        guard result.exitCode == 0 else { return .unavailable }
        let raw = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return LoginItemStatus(rawValue: raw) ?? .unavailable
    }

    public static func isEnabled(appPath: String? = nil) -> Bool {
        currentStatus(appPath: appPath).isEnabled
    }

    public static func setEnabled(
        _ enabled: Bool,
        appPath: String? = nil,
        legacyPlistURL: URL = LaunchAgentManager.plistURL()
    ) throws {
        // Always clean up the v0.2.4 LaunchAgent plist so macOS does not show a duplicate "open" background item.
        try? removeLegacyPlist(plistURL: legacyPlistURL)

        if isRunningInsideMainAppBundle {
            try applyInAppBundle(enabled)
            return
        }

        let executable = appExecutablePath(preferredPath: appPath)
        guard FileManager.default.isExecutableFile(atPath: executable) else {
            throw NSError(
                domain: OpenHereConstants.appBundleID,
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "OpenHere.app not found at \(resolveAppPath(preferredPath: appPath)). Run 'openhere enable' first."
                ]
            )
        }

        let result = runHelper(executable: executable, command: enabled ? "on" : "off")
        if result.exitCode != 0 {
            let detail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            throw NSError(
                domain: OpenHereConstants.appBundleID,
                code: Int(result.exitCode),
                userInfo: [
                    NSLocalizedDescriptionKey: detail.isEmpty ? "Failed to update macOS Login Item (exit \(result.exitCode))." : detail
                ]
            )
        }
    }

    /// Invoked inside `OpenHere.app/Contents/MacOS/OpenHere --login-item <on|off|status>`
    /// so CLI commands can manage `SMAppService.mainApp` in the app bundle context.
    public static func handleAppHelperCommand(_ command: String) -> Int32 {
        switch command.lowercased() {
        case "status":
            print(mapStatus(SMAppService.mainApp.status).rawValue)
            return 0
        case "on":
            do {
                try removeLegacyPlist()
                try applyInAppBundle(true)
                return 0
            } catch {
                fputs("\(error.localizedDescription)\n", stderr)
                return 1
            }
        case "off":
            do {
                try removeLegacyPlist()
                try applyInAppBundle(false)
                return 0
            } catch {
                fputs("\(error.localizedDescription)\n", stderr)
                return 1
            }
        default:
            fputs("Unknown login-item command: \(command)\n", stderr)
            return 1
        }
    }

    private static func applyInAppBundle(_ enabled: Bool) throws {
        let service = SMAppService.mainApp
        if enabled {
            if service.status != .enabled {
                try service.register()
            }
        } else {
            if service.status == .enabled || service.status == .requiresApproval {
                try service.unregister()
            }
        }
    }

    private static func runHelper(executable: String, command: String) -> (exitCode: Int32, stdout: String, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = [helperFlag, command]
        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = errPipe
        do {
            try proc.run()
            proc.waitUntilExit()
            let out = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            return (proc.terminationStatus, out, err)
        } catch {
            return (-1, "", error.localizedDescription)
        }
    }
}
