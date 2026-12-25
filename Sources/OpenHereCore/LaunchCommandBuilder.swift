import Foundation

public enum LaunchPlan: Equatable, Sendable {
    /// Launch an application bundle passing target file/folder URLs directly via NSWorkspace.
    case openURLWithApp(appPath: String, targetPaths: [String])
    /// Execute a process directly with exact argv (no shell interpolation), optionally activating an app afterwards.
    case runProcess(executable: String, arguments: [String], workingDirectory: String?, activateAppPath: String?)
    /// Run a small, safely escaped AppleScript snippet (used only for terminals that require it to run an initial command, e.g., Terminal.app / iTerm2).
    case runAppleScript(script: String)
    /// Run a user-defined custom shell command via `/bin/zsh -lc`.
    case runShellCommand(command: String, workingDirectory: String)
}

public enum LaunchCommandBuilder {
    /// Strictly escapes a string for safe inclusion inside POSIX sh/zsh single quotes.
    /// Guarantees immunity to $, `, ", \, spaces, semicolons, and newlines.
    public static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Strictly escapes a string for safe inclusion inside an AppleScript double-quoted literal.
    public static func appleScriptEscape(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    /// Resolves a target path to a directory if the user clicked a file (for terminals & agents).
    public static func directoryForPath(_ path: String) -> String {
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isDir) {
            return isDir.boolValue ? path : (path as NSString).deletingLastPathComponent
        }
        return path
    }

    /// Builds a launch plan for opening `targetPath` in a terminal, editor, AI agent, or custom launcher.
    public static func buildPlan(
        for detected: DetectedLauncher,
        targetPath: String,
        config: OpenHereConfig,
        allDetected: [DetectedLauncher]
    ) -> LaunchPlan? {
        let launcher = detected.launcher
        switch launcher.category {
        case .terminal:
            let dir = directoryForPath(targetPath)
            return buildTerminalPlan(detected: detected, directory: dir, config: config)

        case .editor:
            if let appPath = detected.resolvedAppPath {
                return .openURLWithApp(appPath: appPath, targetPaths: [targetPath])
            }
            if let cliPath = detected.resolvedCLIPath {
                return .runProcess(executable: cliPath, arguments: [targetPath], workingDirectory: directoryForPath(targetPath), activateAppPath: nil)
            }
            return nil

        case .agent:
            let dir = directoryForPath(targetPath)
            guard let hostTerminal = BuiltinRegistry.effectiveAgentHostTerminal(config: config, detected: allDetected) else {
                return nil
            }
            if let template = launcher.commandTemplate?.trimmingCharacters(in: .whitespacesAndNewlines), !template.isEmpty {
                let name = (targetPath as NSString).lastPathComponent
                let rendered = template
                    .replacingOccurrences(of: "{path}", with: shellQuote(targetPath))
                    .replacingOccurrences(of: "{dir}", with: shellQuote(dir))
                    .replacingOccurrences(of: "{name}", with: shellQuote(name))
                return buildAgentCommandInTerminalPlan(
                    shellCommand: rendered,
                    agentName: launcher.name,
                    hostTerminal: hostTerminal,
                    directory: dir,
                    config: config
                )
            }
            let agentCommand = detected.resolvedCLIPath ?? launcher.cliBinary ?? launcher.id
            return buildAgentInTerminalPlan(
                agentExecutable: agentCommand,
                agentName: launcher.name,
                hostTerminal: hostTerminal,
                directory: dir,
                config: config
            )

        case .custom:
            return buildCustomPlan(detected: detected, targetPath: targetPath)
        }
    }

    private static func buildTerminalPlan(
        detected: DetectedLauncher,
        directory: String,
        config: OpenHereConfig
    ) -> LaunchPlan? {
        let id = detected.id

        // First-class Rex support with configurable mode
        if id == "rex" {
            switch config.rexLaunchMode {
            case .appNative:
                if let appPath = detected.resolvedAppPath {
                    return .openURLWithApp(appPath: appPath, targetPaths: [directory])
                }
                if let cli = detected.resolvedCLIPath {
                    return .runProcess(executable: cli, arguments: ["new", "--cwd", directory], workingDirectory: directory, activateAppPath: detected.resolvedAppPath)
                }
                return nil

            case .newSession:
                if let cli = detected.resolvedCLIPath {
                    let label = sanitizeRexLabel((directory as NSString).lastPathComponent)
                    var args = ["new"]
                    if !label.isEmpty { args.append(label) }
                    args.append(contentsOf: ["--cwd", directory])
                    return .runProcess(executable: cli, arguments: args, workingDirectory: directory, activateAppPath: detected.resolvedAppPath)
                }
                if let appPath = detected.resolvedAppPath {
                    return .openURLWithApp(appPath: appPath, targetPaths: [directory])
                }
                return nil

            case .newWindow:
                if let cli = detected.resolvedCLIPath {
                    let label = sanitizeRexLabel((directory as NSString).lastPathComponent)
                    var args = ["window", "new"]
                    if !label.isEmpty { args.append(label) }
                    args.append(contentsOf: ["--cwd", directory])
                    return .runProcess(executable: cli, arguments: args, workingDirectory: directory, activateAppPath: detected.resolvedAppPath)
                }
                if let appPath = detected.resolvedAppPath {
                    return .openURLWithApp(appPath: appPath, targetPaths: [directory])
                }
                return nil
            }
        }

        // WezTerm CLI opens a tab/window cleanly at cwd
        if id == "wezterm", let cli = detected.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["start", "--cwd", directory],
                workingDirectory: directory,
                activateAppPath: detected.resolvedAppPath
            )
        }

        // kitty CLI
        if id == "kitty", let cli = detected.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--single-instance", "--directory", directory],
                workingDirectory: directory,
                activateAppPath: detected.resolvedAppPath
            )
        }

        // Alacritty CLI
        if id == "alacritty", let cli = detected.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--working-directory", directory],
                workingDirectory: directory,
                activateAppPath: detected.resolvedAppPath
            )
        }

        // Default for iTerm2, Ghostty, Warp, Tabby, WeTERM, Otty, Hyper, Terminal.app:
        // NSWorkspace open directory directly with the application bundle (injection-free!).
        if let appPath = detected.resolvedAppPath {
            return .openURLWithApp(appPath: appPath, targetPaths: [directory])
        }
        return nil
    }

    public static func buildAgentInTerminalPlan(
        agentExecutable: String,
        agentName: String,
        hostTerminal: DetectedLauncher,
        directory: String,
        config: OpenHereConfig
    ) -> LaunchPlan? {
        let hostID = hostTerminal.id
        let quotedDir = shellQuote(directory)
        let quotedBin = shellQuote(agentExecutable)

        // Rex: native CLI spawns an interactive session/window running the agent directly!
        if hostID == "rex", let rexCLI = hostTerminal.resolvedCLIPath {
            let folderName = sanitizeRexLabel((directory as NSString).lastPathComponent)
            let label = folderName.isEmpty ? agentName.lowercased() : "\(folderName)-\(agentName.lowercased().replacingOccurrences(of: " ", with: "-"))"
            let subcmd: [String] = (config.rexLaunchMode == .newWindow)
                ? ["window", "new", label, "--cwd", directory, "--interactive", "--keep-open", "--", agentExecutable]
                : ["new", label, "--cwd", directory, "--interactive", "--keep-open", "--", agentExecutable]
            return .runProcess(
                executable: rexCLI,
                arguments: subcmd,
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        // iTerm2: safe AppleScript launching a new window/tab with quoted command
        if hostID == "iterm" {
            let cmd = "cd \(quotedDir) && \(quotedBin)"
            let escapedCmd = appleScriptEscape(cmd)
            let script = """
            tell application "iTerm"
                activate
                set newWindow to (create window with default profile)
                tell current session of newWindow
                    write text "\(escapedCmd)"
                end tell
            end tell
            """
            return .runAppleScript(script: script)
        }

        // Ghostty: native CLI `-e`
        if hostID == "ghostty", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--working-directory=\(directory)", "-e", "/bin/zsh", "-ilc", "\(quotedBin); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        // WezTerm
        if hostID == "wezterm", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["start", "--cwd", directory, "--", "/bin/zsh", "-ilc", "\(quotedBin); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        // kitty
        if hostID == "kitty", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--single-instance", "--directory", directory, "/bin/zsh", "-ilc", "\(quotedBin); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        // Fallback (Terminal.app and terminals without direct -e CLI): safe AppleScript in Terminal.app
        let cmd = "cd \(quotedDir) && \(quotedBin)"
        let escapedCmd = appleScriptEscape(cmd)
        let script = """
        tell application "Terminal"
            activate
            do script "\(escapedCmd)"
        end tell
        """
        return .runAppleScript(script: script)
    }

    /// Launches a custom AI agent command line (e.g. `grok --model grok-4`) inside the host terminal.
    public static func buildAgentCommandInTerminalPlan(
        shellCommand: String,
        agentName: String,
        hostTerminal: DetectedLauncher,
        directory: String,
        config: OpenHereConfig
    ) -> LaunchPlan? {
        let hostID = hostTerminal.id
        let quotedDir = shellQuote(directory)

        if hostID == "rex", let rexCLI = hostTerminal.resolvedCLIPath {
            let folderName = sanitizeRexLabel((directory as NSString).lastPathComponent)
            let agentSlug = sanitizeRexLabel(agentName)
            let label = folderName.isEmpty ? agentSlug : "\(folderName)-\(agentSlug)"
            let subcmd: [String] = (config.rexLaunchMode == .newWindow)
                ? ["window", "new", label, "--cwd", directory, "--interactive", "--keep-open", "--", "/bin/zsh", "-ilc", shellCommand]
                : ["new", label, "--cwd", directory, "--interactive", "--keep-open", "--", "/bin/zsh", "-ilc", shellCommand]
            return .runProcess(
                executable: rexCLI,
                arguments: subcmd,
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        if hostID == "iterm" {
            let cmd = "cd \(quotedDir) && \(shellCommand)"
            let escapedCmd = appleScriptEscape(cmd)
            let script = """
            tell application "iTerm"
                activate
                set newWindow to (create window with default profile)
                tell current session of newWindow
                    write text "\(escapedCmd)"
                end tell
            end tell
            """
            return .runAppleScript(script: script)
        }

        if hostID == "ghostty", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--working-directory=\(directory)", "-e", "/bin/zsh", "-ilc", "\(shellCommand); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        if hostID == "wezterm", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["start", "--cwd", directory, "--", "/bin/zsh", "-ilc", "\(shellCommand); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        if hostID == "kitty", let cli = hostTerminal.resolvedCLIPath {
            return .runProcess(
                executable: cli,
                arguments: ["--single-instance", "--directory", directory, "/bin/zsh", "-ilc", "\(shellCommand); exec /bin/zsh -il"],
                workingDirectory: directory,
                activateAppPath: hostTerminal.resolvedAppPath
            )
        }

        let cmd = "cd \(quotedDir) && \(shellCommand)"
        let escapedCmd = appleScriptEscape(cmd)
        let script = """
        tell application "Terminal"
            activate
            do script "\(escapedCmd)"
        end tell
        """
        return .runAppleScript(script: script)
    }

    private static func buildCustomPlan(detected: DetectedLauncher, targetPath: String) -> LaunchPlan? {
        let dir = directoryForPath(targetPath)
        if let template = detected.launcher.commandTemplate, !template.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let name = (targetPath as NSString).lastPathComponent
            let rendered = template
                .replacingOccurrences(of: "{path}", with: shellQuote(targetPath))
                .replacingOccurrences(of: "{dir}", with: shellQuote(dir))
                .replacingOccurrences(of: "{name}", with: shellQuote(name))
            return .runShellCommand(command: rendered, workingDirectory: dir)
        }
        if let appPath = detected.resolvedAppPath {
            return .openURLWithApp(appPath: appPath, targetPaths: [targetPath])
        }
        return nil
    }

    public static func sanitizeRexLabel(_ raw: String) -> String {
        let lower = raw.lowercased()
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let mapped = lower.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        let collapsed = String(mapped)
            .replacingOccurrences(of: "-+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-_"))
        return String(collapsed.prefix(32))
    }
}
