import AppKit
import Foundation
import OpenHereCore

public final class LauncherExecutor {
    public static let shared = LauncherExecutor()

    private init() {}

    @discardableResult
    public func execute(launcherID: String, targetPath: String) -> Bool {
        let config = ConfigStore.shared.loadConfig()
        let detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)

        let resolved: DetectedLauncher?
        if launcherID == "default-terminal" {
            resolved = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected)
        } else {
            resolved = detected.first(where: { $0.id == launcherID })
        }

        guard let target = resolved,
              let plan = LaunchCommandBuilder.buildPlan(
                for: target,
                targetPath: targetPath,
                config: config,
                allDetected: detected
              ) else {
            return false
        }

        return execute(plan: plan)
    }

    @discardableResult
    public func execute(plan: LaunchPlan) -> Bool {
        switch plan {
        case let .openURLWithApp(appPath, targetPaths):
            let appURL = URL(fileURLWithPath: appPath)
            let urls = targetPaths.map { URL(fileURLWithPath: $0) }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            NSWorkspace.shared.open(urls, withApplicationAt: appURL, configuration: configuration) { _, error in
                if let error {
                    NSLog("[OpenHere] NSWorkspace open failed: %@", error.localizedDescription)
                }
            }
            return true

        case let .runProcess(executable, arguments, workingDirectory, activateAppPath):
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            if let workingDirectory {
                process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
            }
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = EnvironmentResolver.shared.resolvedPATH()
            process.environment = env
            process.standardOutput = Pipe()
            process.standardError = Pipe()

            do {
                try process.run()
                if let activateAppPath {
                    let appURL = URL(fileURLWithPath: activateAppPath)
                    let cfg = NSWorkspace.OpenConfiguration()
                    cfg.activates = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        NSWorkspace.shared.openApplication(at: appURL, configuration: cfg, completionHandler: nil)
                    }
                }
                return true
            } catch {
                NSLog("[OpenHere] Failed to run %@: %@", executable, error.localizedDescription)
                return false
            }

        case let .runAppleScript(script):
            var errorInfo: NSDictionary?
            guard let appleScript = NSAppleScript(source: script) else { return false }
            appleScript.executeAndReturnError(&errorInfo)
            if let errorInfo {
                NSLog("[OpenHere] AppleScript error: %@", errorInfo.description)
                return false
            }
            return true

        case let .runShellCommand(command, workingDirectory):
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", command]
            process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = EnvironmentResolver.shared.resolvedPATH()
            process.environment = env
            process.standardOutput = Pipe()
            process.standardError = Pipe()
            do {
                try process.run()
                return true
            } catch {
                NSLog("[OpenHere] Failed to run custom shell command: %@", error.localizedDescription)
                return false
            }
        }
    }

    public func openParentFolder(of directory: String) {
        let url = URL(fileURLWithPath: directory)
        let parent = url.deletingLastPathComponent()
        guard parent.path != url.path else { return }
        NSWorkspace.shared.open(parent)
    }
}
