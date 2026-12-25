import Foundation

public enum LaunchAgentManager {
    public static let label = OpenHereConstants.appBundleID

    public static func plistURL(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> URL {
        homeDirectory
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
            .appendingPathComponent("\(label).plist")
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
        let installed = defaultAppPath(homeDirectory: homeDirectory)
        if FileManager.default.fileExists(atPath: installed) {
            return installed
        }
        let bundleURL = Bundle.main.bundleURL
        if bundleURL.pathExtension == "app",
           Bundle.main.bundleIdentifier == OpenHereConstants.appBundleID {
            return bundleURL.path
        }
        if FileManager.default.fileExists(atPath: "/Applications/OpenHere.app") {
            return "/Applications/OpenHere.app"
        }
        return installed
    }

    public static func buildPlistDictionary(appPath: String) -> [String: Any] {
        [
            "Label": label,
            "ProgramArguments": ["/usr/bin/open", "-g", appPath],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
            "LimitLoadToSessionType": "Aqua"
        ]
    }

    public static func isEnabled(plistURL: URL = LaunchAgentManager.plistURL()) -> Bool {
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            return false
        }
        return (plist["RunAtLoad"] as? Bool) == true
    }

    public static func setEnabled(
        _ enabled: Bool,
        appPath: String? = nil,
        plistURL: URL = LaunchAgentManager.plistURL()
    ) throws {
        let fm = FileManager.default
        if enabled {
            let resolvedPath = resolveAppPath(preferredPath: appPath)
            let dir = plistURL.deletingLastPathComponent()
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            let dict = buildPlistDictionary(appPath: resolvedPath)
            let data = try PropertyListSerialization.data(
                fromPropertyList: dict,
                format: .xml,
                options: 0
            )
            try data.write(to: plistURL, options: .atomic)
        } else {
            if fm.fileExists(atPath: plistURL.path) {
                try fm.removeItem(at: plistURL)
            }
        }
    }
}
