import AppKit
import Foundation

public struct BuiltinRegistry: Sendable {
    public static let terminals: [Launcher] = [
        Launcher(id: "rex", name: "Rex", category: .terminal, bundleID: "com.superlogical.rex", cliBinary: "rex", iconSymbol: "terminal.fill"),
        Launcher(id: "ghostty", name: "Ghostty", category: .terminal, bundleID: "com.mitchellh.ghostty", cliBinary: "ghostty", iconSymbol: "terminal"),
        Launcher(id: "iterm", name: "iTerm2", category: .terminal, bundleID: "com.googlecode.iterm2", iconSymbol: "terminal"),
        Launcher(id: "warp", name: "Warp", category: .terminal, bundleID: "dev.warp.Warp-Stable", iconSymbol: "terminal"),
        Launcher(id: "wezterm", name: "WezTerm", category: .terminal, bundleID: "com.github.wez.wezterm", cliBinary: "wezterm", iconSymbol: "terminal"),
        Launcher(id: "kitty", name: "kitty", category: .terminal, bundleID: "net.kovidgoyal.kitty", cliBinary: "kitty", iconSymbol: "terminal"),
        Launcher(id: "alacritty", name: "Alacritty", category: .terminal, bundleID: "org.alacritty", cliBinary: "alacritty", iconSymbol: "terminal"),
        Launcher(id: "tabby", name: "Tabby", category: .terminal, bundleID: "org.tabby", iconSymbol: "terminal"),
        Launcher(id: "weterm", name: "WeTERM", category: .terminal, bundleID: "com.tencent.weterm", iconSymbol: "terminal"),
        Launcher(id: "otty", name: "Otty", category: .terminal, bundleID: "io.appmakes.otty", iconSymbol: "terminal"),
        Launcher(id: "hyper", name: "Hyper", category: .terminal, bundleID: "co.zeit.hyper", iconSymbol: "terminal"),
        Launcher(id: "terminal", name: "Terminal", category: .terminal, bundleID: "com.apple.Terminal", iconSymbol: "apple.terminal")
    ]

    public static let editors: [Launcher] = [
        Launcher(id: "vscode", name: "Visual Studio Code", category: .editor, bundleID: "com.microsoft.VSCode", cliBinary: "code", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "vscode-insiders", name: "VS Code Insiders", category: .editor, bundleID: "com.microsoft.VSCodeInsiders", cliBinary: "code-insiders", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "cursor", name: "Cursor", category: .editor, bundleID: "com.todesktop.230313mzl4w4u92", cliBinary: "cursor", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "windsurf", name: "Windsurf", category: .editor, bundleID: "com.exafunction.windsurf", cliBinary: "windsurf", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "zed", name: "Zed", category: .editor, bundleID: "dev.zed.Zed", cliBinary: "zed", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "codebuddy", name: "CodeBuddy CN", category: .editor, bundleID: "com.tencent.codebuddycn", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "xcode", name: "Xcode", category: .editor, bundleID: "com.apple.dt.Xcode", iconSymbol: "hammer"),
        Launcher(id: "clion", name: "CLion", category: .editor, bundleID: "com.jetbrains.CLion", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "intellij", name: "IntelliJ IDEA", category: .editor, bundleID: "com.jetbrains.intellij", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "intellij-ce", name: "IntelliJ IDEA CE", category: .editor, bundleID: "com.jetbrains.intellij.ce", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "pycharm", name: "PyCharm", category: .editor, bundleID: "com.jetbrains.pycharm", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "webstorm", name: "WebStorm", category: .editor, bundleID: "com.jetbrains.WebStorm", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "goland", name: "GoLand", category: .editor, bundleID: "com.jetbrains.goland", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "rustrover", name: "RustRover", category: .editor, bundleID: "com.jetbrains.rustrover", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "android-studio", name: "Android Studio", category: .editor, bundleID: "com.google.android.studio", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "sublime", name: "Sublime Text", category: .editor, bundleID: "com.sublimetext.4", cliBinary: "subl", iconSymbol: "doc.text"),
        Launcher(id: "nova", name: "Nova", category: .editor, bundleID: "com.panic.Nova", iconSymbol: "sparkles"),
        Launcher(id: "vscodium", name: "VSCodium", category: .editor, bundleID: "com.visualstudio.code.oss", cliBinary: "codium", iconSymbol: "chevron.left.forwardslash.chevron.right")
    ]

    public static let agents: [Launcher] = [
        Launcher(id: "claude", name: "Claude Code", category: .agent, cliBinary: "claude", iconSymbol: "sparkles"),
        Launcher(id: "codex", name: "Codex CLI", category: .agent, cliBinary: "codex", iconSymbol: "cpu"),
        Launcher(id: "grok", name: "Grok CLI", category: .agent, cliBinary: "grok", iconSymbol: "bolt.circle"),
        Launcher(id: "gemini", name: "Gemini CLI", category: .agent, cliBinary: "gemini", iconSymbol: "wand.and.stars"),
        Launcher(id: "cursor-agent", name: "Cursor Agent", category: .agent, cliBinary: "cursor-agent", iconSymbol: "cursorarrow.rays"),
        Launcher(id: "opencode", name: "OpenCode", category: .agent, cliBinary: "opencode", iconSymbol: "chevron.left.forwardslash.chevron.right"),
        Launcher(id: "aider", name: "Aider", category: .agent, cliBinary: "aider", iconSymbol: "bubble.left.and.text.bubble.right"),
        Launcher(id: "goose", name: "Goose", category: .agent, cliBinary: "goose", iconSymbol: "bird"),
        Launcher(id: "amp", name: "Amp", category: .agent, cliBinary: "amp", iconSymbol: "bolt.fill"),
        Launcher(id: "qwen", name: "Qwen Code", category: .agent, cliBinary: "qwen", iconSymbol: "sparkles"),
        Launcher(id: "kimi", name: "Kimi CLI", category: .agent, cliBinary: "kimi", iconSymbol: "moon.stars"),
        Launcher(id: "droid", name: "Factory Droid", category: .agent, cliBinary: "droid", iconSymbol: "cpu.fill"),
        Launcher(id: "copilot", name: "GitHub Copilot CLI", category: .agent, cliBinary: "copilot", iconSymbol: "person.badge.shield.checkmark")
    ]

    public static var allBuiltins: [Launcher] {
        terminals + editors + agents
    }

    public static func detectInstalled(
        config: OpenHereConfig,
        resolver: EnvironmentResolver = .shared
    ) -> [DetectedLauncher] {
        var results: [DetectedLauncher] = []

        for launcher in allBuiltins {
            let appPath = resolveApplicationPath(bundleID: launcher.bundleID, explicitPath: launcher.appPath)
            let cliPath = launcher.cliBinary.flatMap { resolver.findExecutable(named: $0) }
            var adjustedLauncher = launcher
            if let appPath, launcher.category == .editor {
                let actualName = URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
                if !actualName.isEmpty && !actualName.lowercased().contains(launcher.name.lowercased())
                    && !launcher.name.lowercased().contains(actualName.lowercased()) {
                    adjustedLauncher.name = actualName
                }
            }
            let detected = DetectedLauncher(
                launcher: adjustedLauncher,
                resolvedAppPath: appPath,
                resolvedCLIPath: cliPath
            )
            if detected.isAvailable {
                results.append(detected)
            }
        }

        for custom in config.customLaunchers {
            let appPath = resolveApplicationPath(bundleID: custom.bundleID, explicitPath: custom.appPath)
            let cliPath = custom.cliBinary.flatMap { resolver.findExecutable(named: $0) }
            results.append(DetectedLauncher(
                launcher: custom,
                resolvedAppPath: appPath,
                resolvedCLIPath: cliPath
            ))
        }

        return results
    }

    public static func resolveApplicationPath(bundleID: String?, explicitPath: String?) -> String? {
        let fm = FileManager.default
        if let explicitPath, fm.fileExists(atPath: explicitPath) {
            return explicitPath
        }
        if let bundleID,
           let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID),
           fm.fileExists(atPath: appURL.path) {
            return appURL.path
        }
        return nil
    }

    /// Selects the active default terminal: user choice if installed, otherwise highest-priority installed terminal.
    public static func effectiveDefaultTerminal(
        config: OpenHereConfig,
        detected: [DetectedLauncher]
    ) -> DetectedLauncher? {
        let terminals = detected.filter { $0.launcher.category == .terminal && config.isLauncherEnabled($0.id) }
        if let preferredID = config.defaultTerminalID,
           let found = terminals.first(where: { $0.id == preferredID }) {
            return found
        }
        return terminals.first
    }

    /// Selects the terminal used to host CLI AI Agents.
    public static func effectiveAgentHostTerminal(
        config: OpenHereConfig,
        detected: [DetectedLauncher]
    ) -> DetectedLauncher? {
        let terminals = detected.filter { $0.launcher.category == .terminal }
        if let preferredID = config.agentHostTerminalID,
           let found = terminals.first(where: { $0.id == preferredID }) {
            return found
        }
        return effectiveDefaultTerminal(config: config, detected: detected)
    }
}
