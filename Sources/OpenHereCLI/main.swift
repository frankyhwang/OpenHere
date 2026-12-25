import AppKit
import Foundation
import OpenHereCore

struct OpenHereCLI {
    static let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
    static let installedAppURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Applications/OpenHere.app")

    static func run(arguments: [String]) -> Int32 {
        let args = Array(arguments.dropFirst())
        guard let subcommand = args.first else {
            printUsage()
            return 0
        }

        switch subcommand {
        case "help", "-h", "--help":
            printUsage()
            return 0
        case "version", "-v", "--version":
            print("openhere \(OpenHereConstants.version)")
            return 0
        case "list", "ls":
            return cmdList(Array(args.dropFirst()))
        case "finder-path":
            return cmdFinderPath()
        case "refresh", "rescan":
            return cmdRefresh()
        case "agent":
            return cmdAgent(Array(args.dropFirst()))
        case "default":
            return cmdDefault(Array(args.dropFirst()))
        case "rex-mode":
            return cmdRexMode(Array(args.dropFirst()))
        case "toolbar-mode":
            return cmdToolbarMode(Array(args.dropFirst()))
        case "language", "lang":
            return cmdLanguage(Array(args.dropFirst()))
        case "autostart", "login-item":
            return cmdAutostart(Array(args.dropFirst()))
        case "open":
            return cmdOpen(Array(args.dropFirst()))
        case "settings":
            return cmdSettings()
        case "enable":
            return cmdEnable(Array(args.dropFirst()))
        case "disable":
            return cmdDisable()
        case "status", "doctor":
            return cmdDoctor()
        default:
            fputs("Unknown command: \(subcommand)\n\n", stderr)
            printUsage()
            return 1
        }
    }

    static func printUsage() {
        print("""
        OpenHere \(OpenHereConstants.version) — Modern macOS Finder launcher for terminals, editors & AI agents

        Usage:
          openhere enable [app_path]       Register & enable OpenHere Finder extension and launch app
          openhere disable                 Disable OpenHere Finder extension
          openhere status | doctor         Check Finder extension, config, and detected tools
          openhere list [--json] [--cached] List all detected terminals, editors, AI agents, and custom launchers
          openhere finder-path             Print the active Finder folder/selection path (works in iCloud Drive)
          openhere refresh                 Sync ~/.config/openhere/config.json and rescan installed apps/CLIs
          openhere agent <subcommand>      Manage AI agents: list | add <name> <cli_or_cmd> | remove <id_or_name>
          openhere default [id|auto]       Show or set the default terminal (e.g. rex, iterm, ghostty, terminal)
          openhere rex-mode [mode]         Show or set Rex launch mode (app_native | new_session | new_window)
          openhere toolbar-mode [mode]     Show or set Finder toolbar click mode (direct | menu)
          openhere language [lang]         Show or set UI language (system | en | zh-Hans)
          openhere autostart [on|off]      Show or toggle Launch at Login (System Settings → Open at Login)
          openhere open [path] [--with id] Open a folder/file (default: current directory) with a launcher
          openhere settings                Open the OpenHere Settings window
          openhere version                 Print version
        """)
    }

    private struct JSONLauncherItem: Encodable {
        let id: String
        let name: String
        let category: String
        let enabled: Bool
        let isDefault: Bool
        let isBuiltin: Bool
        let appPath: String?
        let cliPath: String?
        let cliBinary: String?
        let commandTemplate: String?
        let iconPath: String?
        let iconIsTemplate: Bool
    }

    private struct JSONListOutput: Encodable {
        let version: String
        let defaultTerminalID: String?
        let rexLaunchMode: String
        let toolbarClickMode: String
        let language: String
        let launchAtLogin: Bool
        let appBundlePath: String?
        let launchers: [JSONLauncherItem]
    }

    static func cmdList(_ args: [String]) -> Int32 {
        let asJSON = args.contains("--json")
        let useCached = args.contains("--cached")

        let config = ConfigStore.shared.loadConfig()
        let detected: [DetectedLauncher]
        if useCached, let cached = ConfigStore.shared.loadDetectedLaunchers(), !cached.isEmpty {
            detected = cached
        } else {
            detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        }
        let defTerm = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected)?.id

        if asJSON {
            let appPath = LaunchAgentManager.resolveAppPath()
            let appExists = FileManager.default.fileExists(atPath: appPath)
            let resourcesDir = URL(fileURLWithPath: appPath).appendingPathComponent("Contents/Resources")

            let items = detected.map { item -> JSONLauncherItem in
                var iconPath: String?
                var iconIsTemplate = false
                if item.resolvedAppPath == nil, appExists,
                   let brand = LauncherIconResolver.bundledAgentIconFile(
                       for: item.launcher,
                       inResourcesDirectory: resourcesDir
                   ) {
                    iconPath = brand.path
                    iconIsTemplate = brand.isTemplate
                }
                return JSONLauncherItem(
                    id: item.id,
                    name: item.launcher.name,
                    category: item.launcher.category.rawValue,
                    enabled: config.isLauncherEnabled(item.id),
                    isDefault: item.id == defTerm,
                    isBuiltin: item.launcher.isBuiltin,
                    appPath: item.resolvedAppPath,
                    cliPath: item.resolvedCLIPath,
                    cliBinary: item.launcher.cliBinary,
                    commandTemplate: item.launcher.commandTemplate,
                    iconPath: iconPath,
                    iconIsTemplate: iconIsTemplate
                )
            }

            let payload = JSONListOutput(
                version: OpenHereConstants.version,
                defaultTerminalID: defTerm,
                rexLaunchMode: config.rexLaunchMode.rawValue,
                toolbarClickMode: config.toolbarClickMode.rawValue,
                language: config.language.rawValue,
                launchAtLogin: config.launchAtLogin,
                appBundlePath: appExists ? appPath : nil,
                launchers: items
            )

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            guard let data = try? encoder.encode(payload),
                  let text = String(data: data, encoding: .utf8) else {
                fputs("Failed to encode launcher list as JSON.\n", stderr)
                return 1
            }
            print(text)
            return 0
        }

        func printGroup(_ title: String, _ cat: LauncherCategory) {
            let items = detected.filter { $0.launcher.category == cat }
            print("\n\(title) (\(items.count)):")
            for item in items {
                let mark = item.id == defTerm ? " [default]" : (!item.launcher.isBuiltin ? " [custom]" : "")
                let state = config.isLauncherEnabled(item.id) ? "enabled" : "disabled"
                let location = item.launcher.commandTemplate ?? item.resolvedAppPath ?? item.resolvedCLIPath ?? item.launcher.cliBinary ?? ""
                print("  • \(item.id.padding(toLength: 16, withPad: " ", startingAt: 0)) \(item.launcher.name)\(mark) (\(state)) — \(location)")
            }
        }

        printGroup("Terminals", .terminal)
        printGroup("Editors & IDEs", .editor)
        printGroup("CLI AI Agents", .agent)
        if detected.contains(where: { $0.launcher.category == .custom }) {
            printGroup("Custom Launchers", .custom)
        }
        print("")
        return 0
    }

    static func cmdFinderPath() -> Int32 {
        if let path = FinderBridge.activeFinderTargetPath() ?? FinderBridge.activeFinderDirectory() {
            print(path)
            return 0
        }
        return 1
    }

    static func cmdRefresh() -> Int32 {
        let config = ConfigStore.shared.loadConfig()
        let detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        if let url = OpenHereAction.refresh.toURL() {
            _ = runShell("/usr/bin/open", ["-g", url.absoluteString])
        }
        let terminals = detected.filter { $0.launcher.category == .terminal }.count
        let editors = detected.filter { $0.launcher.category == .editor }.count
        let agents = detected.filter { $0.launcher.category == .agent }.count
        print("Rescanned installed tools: \(terminals) terminals, \(editors) editors, \(agents) AI agents.")
        print("Finder right-click & toolbar menus will reflect updates immediately.")
        return 0
    }

    static func cmdAgent(_ args: [String]) -> Int32 {
        let sub = args.first ?? "list"
        switch sub {
        case "list", "ls":
            let config = ConfigStore.shared.loadConfig()
            let detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
            let agents = detected.filter { $0.launcher.category == .agent }
            print("CLI AI Agents (\(agents.count)):")
            for item in agents {
                let tag = item.launcher.isBuiltin ? "builtin" : "custom"
                let state = config.isLauncherEnabled(item.id) ? "enabled" : "disabled"
                let detail = item.launcher.commandTemplate ?? item.resolvedCLIPath ?? item.launcher.cliBinary ?? ""
                print("  • \(item.id.padding(toLength: 18, withPad: " ", startingAt: 0)) \(item.launcher.name) [\(tag), \(state)] — \(detail)")
            }
            return 0

        case "add":
            let rest = Array(args.dropFirst())
            var positional: [String] = []
            var explicitID: String?
            var i = 0
            while i < rest.count {
                if rest[i] == "--id", i + 1 < rest.count {
                    explicitID = rest[i + 1]
                    i += 2
                } else {
                    positional.append(rest[i])
                    i += 1
                }
            }
            guard positional.count >= 2 else {
                fputs("Usage: openhere agent add <name> <cli_or_command> [--id <id>]\n", stderr)
                fputs("Example: openhere agent add \"Grok CLI\" grok\n", stderr)
                fputs("         openhere agent add \"My Agent\" \"my-agent --model fast\"\n", stderr)
                return 1
            }
            let name = positional[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let command = positional.dropFirst().joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, !command.isEmpty else {
                fputs("Name and command must not be empty.\n", stderr)
                return 1
            }

            let hasArgs = command.rangeOfCharacter(from: .whitespaces) != nil
            let firstToken = command.split(whereSeparator: { $0.isWhitespace }).first.map(String.init)
            let slug = (explicitID ?? name).lowercased()
                .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
            let id = explicitID ?? (slug.isEmpty ? "agent-\(Int(Date().timeIntervalSince1970) % 10000)" : "agent-\(slug)")

            var config = ConfigStore.shared.loadConfig()
            config.customLaunchers.removeAll { $0.id == id }
            let launcher = Launcher(
                id: id,
                name: name,
                category: .agent,
                cliBinary: firstToken,
                commandTemplate: hasArgs ? command : nil,
                iconSymbol: "sparkles",
                isBuiltin: false
            )
            config.customLaunchers.append(launcher)
            ConfigStore.shared.saveConfig(config)
            ConfigStore.shared.refreshDetectedLaunchers(config: config)
            if let url = OpenHereAction.refresh.toURL() {
                _ = runShell("/usr/bin/open", ["-g", url.absoluteString])
            }

            if let bin = firstToken, let resolved = EnvironmentResolver.shared.findExecutable(named: bin) {
                print("Added AI agent '\(name)' (id: \(id)) -> \(resolved)")
            } else {
                print("Added AI agent '\(name)' (id: \(id)) with command: \(command)")
                print("Note: binary '\(firstToken ?? command)' was not found in default PATH yet; it will still run via your login shell.")
            }
            return 0

        case "remove", "rm", "delete":
            guard let target = args.dropFirst().first, !target.isEmpty else {
                fputs("Usage: openhere agent remove <id_or_name>\n", stderr)
                return 1
            }
            var config = ConfigStore.shared.loadConfig()
            let before = config.customLaunchers.count
            config.customLaunchers.removeAll {
                $0.category == .agent &&
                ($0.id == target || $0.name.lowercased() == target.lowercased() || $0.cliBinary == target)
            }
            if config.customLaunchers.count == before {
                fputs("No custom AI agent matching '\(target)' found. (Built-in agents can be toggled in `openhere settings`.)\n", stderr)
                return 1
            }
            ConfigStore.shared.saveConfig(config)
            ConfigStore.shared.refreshDetectedLaunchers(config: config)
            if let url = OpenHereAction.refresh.toURL() {
                _ = runShell("/usr/bin/open", ["-g", url.absoluteString])
            }
            print("Removed custom AI agent '\(target)'.")
            return 0

        default:
            fputs("Unknown agent subcommand: \(sub)\nUsage: openhere agent [list | add <name> <cli_or_cmd> | remove <id_or_name>]\n", stderr)
            return 1
        }
    }

    static func cmdDefault(_ args: [String]) -> Int32 {
        var config = ConfigStore.shared.loadConfig()
        let detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)

        guard let target = args.first else {
            let eff = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected)
            print("Configured default terminal: \(config.defaultTerminalID ?? "auto")")
            if let eff {
                print("Effective default terminal:  \(eff.launcher.name) (\(eff.id))")
            }
            return 0
        }

        if target == "auto" {
            config.defaultTerminalID = nil
            ConfigStore.shared.saveConfig(config)
            print("Default terminal reset to auto.")
            return 0
        }

        let terminals = detected.filter { $0.launcher.category == .terminal }
        guard let matched = terminals.first(where: { $0.id == target || $0.launcher.name.lowercased() == target.lowercased() }) else {
            fputs("Terminal '\(target)' not found. Installed terminals: \(terminals.map(\.id).joined(separator: ", "))\n", stderr)
            return 1
        }

        config.defaultTerminalID = matched.id
        ConfigStore.shared.saveConfig(config)
        print("Default terminal set to \(matched.launcher.name) (\(matched.id)).")
        return 0
    }

    static func cmdRexMode(_ args: [String]) -> Int32 {
        var config = ConfigStore.shared.loadConfig()
        guard let raw = args.first else {
            print("Current Rex launch mode: \(config.rexLaunchMode.rawValue) (\(config.rexLaunchMode.displayName))")
            print("Options: app_native, new_session, new_window")
            return 0
        }
        guard let mode = RexLaunchMode(rawValue: raw) else {
            fputs("Invalid Rex mode '\(raw)'. Choose: app_native, new_session, new_window\n", stderr)
            return 1
        }
        config.rexLaunchMode = mode
        ConfigStore.shared.saveConfig(config)
        print("Rex launch mode set to \(mode.rawValue) (\(mode.displayName)).")
        return 0
    }

    static func cmdToolbarMode(_ args: [String]) -> Int32 {
        var config = ConfigStore.shared.loadConfig()
        guard let raw = args.first else {
            print("Current toolbar click mode: \(config.toolbarClickMode.rawValue) (\(config.toolbarClickMode.displayName))")
            print("Options: direct, menu")
            return 0
        }
        guard let mode = ToolbarClickMode(rawValue: raw) else {
            fputs("Invalid toolbar mode '\(raw)'. Choose: direct, menu\n", stderr)
            return 1
        }
        config.toolbarClickMode = mode
        ConfigStore.shared.saveConfig(config)
        print("Toolbar click mode set to \(mode.rawValue) (\(mode.displayName)).")
        return 0
    }

    static func cmdLanguage(_ args: [String]) -> Int32 {
        var config = ConfigStore.shared.loadConfig()
        guard let raw = args.first else {
            print("Current UI language: \(config.language.rawValue) (\(config.language.localizedName(in: config.language)))")
            print("Options: system, en, zh-Hans (or zh)")
            return 0
        }
        let normalized = raw.lowercased()
        let selected: AppLanguage
        switch normalized {
        case "system", "auto":
            selected = .system
        case "en", "english":
            selected = .english
        case "zh", "zh-cn", "zh-hans", "chinese":
            selected = .chineseSimplified
        default:
            fputs("Invalid language '\(raw)'. Choose: system, en, zh-Hans\n", stderr)
            return 1
        }
        config.language = selected
        ConfigStore.shared.saveConfig(config)
        if let url = OpenHereAction.refresh.toURL() {
            _ = runShell("/usr/bin/open", ["-g", url.absoluteString])
        }
        print("UI language set to \(selected.rawValue) (\(selected.localizedName(in: selected))).")
        return 0
    }

    static func cmdAutostart(_ args: [String]) -> Int32 {
        var config = ConfigStore.shared.loadConfig()
        guard let raw = args.first else {
            let status = LaunchAgentManager.currentStatus()
            print("Launch at login (System Settings): \(status.displayLabel)")
            print("Launch at login (config):          \(config.launchAtLogin ? "on" : "off")")
            print("Usage: openhere autostart [on | off]")
            return 0
        }

        let enable: Bool
        switch raw.lowercased() {
        case "on", "true", "enable", "enabled", "1", "yes":
            enable = true
        case "off", "false", "disable", "disabled", "0", "no":
            enable = false
        default:
            fputs("Invalid autostart value '\(raw)'. Choose: on | off\n", stderr)
            return 1
        }

        config.launchAtLogin = enable
        ConfigStore.shared.saveConfig(config)
        do {
            try LaunchAgentManager.setEnabled(enable)
        } catch {
            fputs("Failed to update Login Item: \(error.localizedDescription)\n", stderr)
            return 1
        }
        if let url = OpenHereAction.refresh.toURL() {
            _ = runShell("/usr/bin/open", ["-g", url.absoluteString])
        }
        if enable {
            print("Launch at login enabled (System Settings → General → Login Items & Extensions → Open at Login).")
        } else {
            print("Launch at login disabled (removed from Open at Login).")
        }
        return 0
    }

    static func cmdOpen(_ args: [String]) -> Int32 {
        var targetPath = FileManager.default.currentDirectoryPath
        var launcherID = "default-terminal"

        var i = 0
        while i < args.count {
            if (args[i] == "--with" || args[i] == "-w"), i + 1 < args.count {
                launcherID = args[i + 1]
                i += 2
            } else {
                targetPath = (args[i] as NSString).expandingTildeInPath
                if !targetPath.hasPrefix("/") {
                    targetPath = (FileManager.default.currentDirectoryPath as NSString).appendingPathComponent(targetPath)
                }
                i += 1
            }
        }

        guard let url = OpenHereAction.launch(launcherID: launcherID, path: targetPath).toURL() else {
            fputs("Failed to build launch URL.\n", stderr)
            return 1
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        proc.arguments = [url.absoluteString]
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus
        } catch {
            fputs("Failed to dispatch open action: \(error.localizedDescription)\n", stderr)
            return 1
        }
    }

    static func cmdSettings() -> Int32 {
        guard let url = OpenHereAction.openSettings.toURL() else { return 1 }
        _ = runShell("/usr/bin/open", [url.absoluteString])
        return 0
    }

    static func resolveBundledAppURL() -> URL? {
        let exeURL: URL
        if let mainExe = Bundle.main.executableURL {
            exeURL = mainExe.resolvingSymlinksInPath()
        } else if let arg0 = CommandLine.arguments.first {
            exeURL = URL(fileURLWithPath: arg0).resolvingSymlinksInPath()
        } else {
            return nil
        }
        // Homebrew Cellar layout: <prefix>/bin/openhere -> <prefix>/OpenHere.app
        let siblingApp = exeURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("OpenHere.app")
        if FileManager.default.fileExists(atPath: siblingApp.path) {
            return siblingApp
        }
        return nil
    }

    static func cmdEnable(_ args: [String]) -> Int32 {
        let fm = FileManager.default
        let sourceAppURL: URL
        if let customPath = args.first {
            sourceAppURL = URL(fileURLWithPath: (customPath as NSString).expandingTildeInPath).resolvingSymlinksInPath()
        } else if let bundled = resolveBundledAppURL() {
            sourceAppURL = bundled
        } else if fm.fileExists(atPath: installedAppURL.path) {
            sourceAppURL = installedAppURL
        } else if fm.fileExists(atPath: "/Applications/OpenHere.app") {
            sourceAppURL = URL(fileURLWithPath: "/Applications/OpenHere.app")
        } else {
            fputs("OpenHere.app not found next to openhere binary, in ~/Applications, or in /Applications.\n", stderr)
            return 1
        }

        let sourceExtPath = sourceAppURL.appendingPathComponent("Contents/PlugIns/OpenHereExtension.appex").path
        guard fm.fileExists(atPath: sourceExtPath) else {
            fputs("Extension not found at \(sourceExtPath)\n", stderr)
            return 1
        }

        // Refresh config & detected apps cache before enabling extension
        let config = ConfigStore.shared.loadConfig()
        ConfigStore.shared.saveConfig(config)
        ConfigStore.shared.refreshDetectedLaunchers(config: config)

        _ = runShell("/usr/bin/pkill", ["-f", "OpenHereExtension.appex"])
        _ = runShell("/usr/bin/pkill", ["-x", "OpenHere"])

        let targetAppURL: URL
        let resolvedTarget = installedAppURL.resolvingSymlinksInPath().path
        let resolvedSource = sourceAppURL.resolvingSymlinksInPath().path
        if resolvedSource != resolvedTarget && resolvedSource != "/Applications/OpenHere.app" {
            let appsDir = installedAppURL.deletingLastPathComponent()
            try? fm.createDirectory(at: appsDir, withIntermediateDirectories: true)
            if fm.fileExists(atPath: installedAppURL.path) {
                try? fm.removeItem(at: installedAppURL)
            }
            do {
                try fm.copyItem(at: sourceAppURL, to: installedAppURL)
                targetAppURL = installedAppURL
            } catch {
                fputs("Failed to copy OpenHere.app to \(installedAppURL.path): \(error.localizedDescription)\n", stderr)
                return 1
            }
        } else {
            targetAppURL = sourceAppURL
        }

        let extPath = targetAppURL.appendingPathComponent("Contents/PlugIns/OpenHereExtension.appex").path
        _ = runShell(lsregister, ["-f", targetAppURL.path])

        var enabled = false
        for _ in 0..<5 {
            _ = runShell("/usr/bin/pluginkit", ["-a", extPath])
            _ = runShell("/usr/bin/pluginkit", ["-e", "use", "-i", OpenHereConstants.extensionBundleID])
            Thread.sleep(forTimeInterval: 0.6)
            let check = runShellCapture("/usr/bin/pluginkit", ["-m", "-i", OpenHereConstants.extensionBundleID])
            if check.contains("+") && check.contains(OpenHereConstants.extensionBundleID) {
                enabled = true
                break
            }
        }

        try? LaunchAgentManager.setEnabled(config.launchAtLogin, appPath: targetAppURL.path)
        _ = runShell("/usr/bin/open", [targetAppURL.path])

        if enabled {
            print("OpenHere \(OpenHereConstants.version) is installed at \(targetAppURL.path) and enabled!")
            if config.launchAtLogin {
                print("Launch at login is enabled (System Settings → General → Login Items & Extensions → Open at Login).")
            }
            print("Right-click inside Finder or add OpenHere via View → Customize Toolbar.")
            return 0
        } else {
            print("Installed OpenHere at \(targetAppURL.path). If the extension does not appear yet, enable it under:")
            print("  System Settings → General → Login Items & Extensions → Finder Extensions")
            return 0
        }
    }

    static func cmdDisable() -> Int32 {
        let fm = FileManager.default
        let extPath = installedAppURL.appendingPathComponent("Contents/PlugIns/OpenHereExtension.appex").path
        _ = runShell("/usr/bin/pluginkit", ["-e", "ignore", "-i", OpenHereConstants.extensionBundleID])
        _ = runShell("/usr/bin/pluginkit", ["-r", extPath])
        _ = runShell("/usr/bin/pkill", ["-f", "OpenHereExtension.appex"])
        _ = runShell("/usr/bin/pkill", ["-x", "OpenHere"])
        try? LaunchAgentManager.setEnabled(false, appPath: installedAppURL.path)
        if fm.fileExists(atPath: installedAppURL.path) {
            _ = runShell(lsregister, ["-u", installedAppURL.path])
            try? fm.removeItem(at: installedAppURL)
        }
        print("OpenHere disabled and removed from \(installedAppURL.path).")
        return 0
    }

    static func cmdDoctor() -> Int32 {
        let config = ConfigStore.shared.loadConfig()
        let detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        let plugin = runShellCapture("/usr/bin/pluginkit", ["-m", "-v", "-i", OpenHereConstants.extensionBundleID])
        let enabled = plugin.contains("+") && plugin.contains(OpenHereConstants.extensionBundleID)
        let defTerm = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected)
        let loginItemStatus = LaunchAgentManager.currentStatus()
        let loginItemText: String
        switch loginItemStatus {
        case .enabled:
            loginItemText = "YES (System Settings → Open at Login)"
        case .requiresApproval:
            loginItemText = "PENDING (requires approval in System Settings)"
        case .notRegistered, .notFound, .unavailable:
            loginItemText = "NO"
        }

        print("OpenHere Doctor (v\(OpenHereConstants.version))")
        print("────────────────────────────────────────")
        print("macOS:              \(ProcessInfo.processInfo.operatingSystemVersionString)")
        print("Extension enabled:  \(enabled ? "YES (+)" : "NO")")
        print("Launch at login:    \(loginItemText)")
        print("Default terminal:   \(defTerm.map { "\($0.launcher.name) (\($0.id))" } ?? "none")")
        print("Rex launch mode:    \(config.rexLaunchMode.rawValue)")
        print("Toolbar click mode: \(config.toolbarClickMode.rawValue)")
        print("Detected terminals: \(detected.filter { $0.launcher.category == .terminal }.map(\.id).joined(separator: ", "))")
        print("Detected editors:   \(detected.filter { $0.launcher.category == .editor }.map(\.id).joined(separator: ", "))")
        print("Detected AI agents: \(detected.filter { $0.launcher.category == .agent }.map(\.id).joined(separator: ", "))")
        print("Custom launchers:   \(config.customLaunchers.count)")
        if !plugin.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            print("PluginKit record:   \(plugin.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
        return enabled ? 0 : 1
    }

    @discardableResult
    static func runShell(_ exe: String, _ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        p.standardOutput = Pipe()
        p.standardError = Pipe()
        do {
            try p.run()
            p.waitUntilExit()
            return p.terminationStatus
        } catch {
            return -1
        }
    }

    static func runShellCapture(_ exe: String, _ args: [String]) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = Pipe()
        do {
            try p.run()
            p.waitUntilExit()
            return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }
}

exit(OpenHereCLI.run(arguments: CommandLine.arguments))
