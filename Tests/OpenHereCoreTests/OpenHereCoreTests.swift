import AppKit
import Foundation
import XCTest
@testable import OpenHereCore

final class OpenHereCoreTests: XCTestCase {
    func testShellQuoteDefendsAgainstCommandInjection() {
        let hostile = "/tmp/foo\"bar'$(whoami)`id`;rm -rf /\nnewline"
        let quoted = LaunchCommandBuilder.shellQuote(hostile)
        XCTAssertTrue(quoted.hasPrefix("'"))
        XCTAssertTrue(quoted.hasSuffix("'"))
        XCTAssertEqual(quoted, "'/tmp/foo\"bar'\\''$(whoami)`id`;rm -rf /\nnewline'")
    }

    func testAppleScriptEscapeHandlesQuotesBackslashesAndNewlines() {
        let raw = "cd \"/tmp/a\\b\"\nwhoami"
        let escaped = LaunchCommandBuilder.appleScriptEscape(raw)
        XCTAssertEqual(escaped, "cd \\\"/tmp/a\\\\b\\\"\\nwhoami")
    }

    func testURLProtocolRoundTrip() {
        let path = "/Users/test/My Folder (v2)/a&b=c?d#e's"
        let actions: [OpenHereAction] = [
            .launch(launcherID: "rex", path: path),
            .newFile(directory: path),
            .openParent(directory: path),
            .copyPath(path: path),
            .copyName(path: OpenHereConstants.activeFinderSentinel),
            .openSettings,
            .refresh
        ]
        for action in actions {
            guard let url = action.toURL() else {
                XCTFail("Failed to encode \(action)")
                return
            }
            let decoded = OpenHereAction.from(url: url)
            XCTAssertEqual(decoded, action, "Round-trip mismatch for \(action)")
        }
    }

    func testRexLaunchModes() {
        let rex = DetectedLauncher(
            launcher: BuiltinRegistry.terminals.first(where: { $0.id == "rex" })!,
            resolvedAppPath: "/Applications/Rex.app",
            resolvedCLIPath: "/usr/local/bin/rex"
        )
        let dir = "/tmp/my-project"

        var cfg = OpenHereConfig()
        cfg.rexLaunchMode = .appNative
        XCTAssertEqual(
            LaunchCommandBuilder.buildPlan(for: rex, targetPath: dir, config: cfg, allDetected: [rex]),
            .openURLWithApp(appPath: "/Applications/Rex.app", targetPaths: [dir])
        )

        cfg.rexLaunchMode = .newSession
        XCTAssertEqual(
            LaunchCommandBuilder.buildPlan(for: rex, targetPath: dir, config: cfg, allDetected: [rex]),
            .runProcess(
                executable: "/usr/local/bin/rex",
                arguments: ["new", "my-project", "--cwd", dir],
                workingDirectory: dir,
                activateAppPath: "/Applications/Rex.app"
            )
        )

        cfg.rexLaunchMode = .newWindow
        XCTAssertEqual(
            LaunchCommandBuilder.buildPlan(for: rex, targetPath: dir, config: cfg, allDetected: [rex]),
            .runProcess(
                executable: "/usr/local/bin/rex",
                arguments: ["window", "new", "my-project", "--cwd", dir],
                workingDirectory: dir,
                activateAppPath: "/Applications/Rex.app"
            )
        )
    }

    func testAgentInRexPlan() {
        let rex = DetectedLauncher(
            launcher: BuiltinRegistry.terminals.first(where: { $0.id == "rex" })!,
            resolvedAppPath: "/Applications/Rex.app",
            resolvedCLIPath: "/opt/rex/rex"
        )
        let claude = DetectedLauncher(
            launcher: BuiltinRegistry.agents.first(where: { $0.id == "claude" })!,
            resolvedAppPath: nil,
            resolvedCLIPath: "/Users/test/.local/bin/claude"
        )
        var cfg = OpenHereConfig()
        cfg.defaultTerminalID = "rex"
        cfg.rexLaunchMode = .newSession

        let plan = LaunchCommandBuilder.buildPlan(for: claude, targetPath: "/tmp/demo app", config: cfg, allDetected: [rex, claude])
        XCTAssertEqual(
            plan,
            .runProcess(
                executable: "/opt/rex/rex",
                arguments: ["new", "demo-app-claude-code", "--cwd", "/tmp/demo app", "--interactive", "--keep-open", "--", "/Users/test/.local/bin/claude"],
                workingDirectory: "/tmp/demo app",
                activateAppPath: "/Applications/Rex.app"
            )
        )
    }

    func testCustomShellCommandEscapesVariables() {
        let custom = DetectedLauncher(
            launcher: Launcher(
                id: "custom-ls",
                name: "Inspect",
                category: .custom,
                commandTemplate: "echo {path} {dir} {name}",
                isBuiltin: false
            )
        )
        let plan = LaunchCommandBuilder.buildPlan(
            for: custom,
            targetPath: "/tmp/dir with 'quotes'",
            config: OpenHereConfig(),
            allDetected: [custom]
        )
        XCTAssertEqual(
            plan,
            .runShellCommand(
                command: "echo '/tmp/dir with '\\''quotes'\\''' '/tmp/dir with '\\''quotes'\\''' 'dir with '\\''quotes'\\'''",
                workingDirectory: "/tmp/dir with 'quotes'"
            )
        )
    }

    func testConfigStoreRoundTrip() {
        let suite = "dev.openhere.test.\(UUID().uuidString)"
        let store = ConfigStore(suiteName: suite, mirrorToConfigFile: false)
        var cfg = OpenHereConfig()
        cfg.defaultTerminalID = "rex"
        cfg.rexLaunchMode = .newWindow
        cfg.disabledLauncherIDs = ["terminal"]
        cfg.menu.collapseIntoSubmenu = true
        store.saveConfig(cfg)

        let loaded = store.loadConfig()
        XCTAssertEqual(loaded, cfg)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    func testSanitizeRexLabel() {
        XCTAssertEqual(LaunchCommandBuilder.sanitizeRexLabel("My Project (2026)!"), "my-project-2026")
        XCTAssertEqual(LaunchCommandBuilder.sanitizeRexLabel("   ___   "), "")
    }

    func testConfigBackwardCompatibleDecoding() throws {
        // Older config JSON without newer keys like toolbarClickMode should decode cleanly with defaults.
        let legacyJSON = """
        {
          "defaultTerminalID": "rex",
          "rexLaunchMode": "new_window",
          "disabledLauncherIDs": ["terminal"]
        }
        """
        let decoded = try JSONDecoder().decode(OpenHereConfig.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.defaultTerminalID, "rex")
        XCTAssertEqual(decoded.rexLaunchMode, .newWindow)
        XCTAssertEqual(decoded.toolbarClickMode, .directTerminal)
        XCTAssertEqual(decoded.language, .system)
        XCTAssertEqual(decoded.disabledLauncherIDs, ["terminal"])
        XCTAssertTrue(decoded.showInMenuBar)
        XCTAssertTrue(decoded.launchAtLogin)
    }

    func testBuiltinAgentsIncludePopularCLIs() {
        let ids = Set(BuiltinRegistry.agents.map(\.id))
        for expected in ["claude", "codex", "grok", "gemini", "cursor-agent", "opencode", "aider", "goose", "amp", "qwen", "kimi", "droid", "copilot"] {
            XCTAssertTrue(ids.contains(expected), "Missing built-in agent: \(expected)")
        }
    }

    func testCustomAgentWithArgumentsInRexAndITerm() {
        let rex = DetectedLauncher(
            launcher: BuiltinRegistry.terminals.first(where: { $0.id == "rex" })!,
            resolvedAppPath: "/Applications/Rex.app",
            resolvedCLIPath: "/opt/rex/rex"
        )
        let iterm = DetectedLauncher(
            launcher: BuiltinRegistry.terminals.first(where: { $0.id == "iterm" })!,
            resolvedAppPath: "/Applications/iTerm.app",
            resolvedCLIPath: nil
        )
        let customAgent = DetectedLauncher(
            launcher: Launcher(
                id: "agent-grok-fast",
                name: "Grok Fast",
                category: .agent,
                cliBinary: "grok",
                commandTemplate: "grok --model grok-4",
                isBuiltin: false
            ),
            resolvedAppPath: nil,
            resolvedCLIPath: "/Users/test/.local/bin/grok"
        )

        var cfg = OpenHereConfig()
        cfg.defaultTerminalID = "rex"
        cfg.rexLaunchMode = .newWindow

        let rexPlan = LaunchCommandBuilder.buildPlan(
            for: customAgent,
            targetPath: "/tmp/demo",
            config: cfg,
            allDetected: [rex, iterm, customAgent]
        )
        XCTAssertEqual(
            rexPlan,
            .runProcess(
                executable: "/opt/rex/rex",
                arguments: ["window", "new", "demo-grok-fast", "--cwd", "/tmp/demo", "--interactive", "--keep-open", "--", "/bin/zsh", "-ilc", "grok --model grok-4"],
                workingDirectory: "/tmp/demo",
                activateAppPath: "/Applications/Rex.app"
            )
        )

        cfg.agentHostTerminalID = "iterm"
        let itermPlan = LaunchCommandBuilder.buildPlan(
            for: customAgent,
            targetPath: "/tmp/my dir",
            config: cfg,
            allDetected: [rex, iterm, customAgent]
        )
        if case let .runAppleScript(script) = itermPlan {
            XCTAssertTrue(script.contains("cd '/tmp/my dir' && grok --model grok-4"))
        } else {
            XCTFail("Expected AppleScript plan for iTerm2, got \(String(describing: itermPlan))")
        }
    }

    func testConfigStoreSyncsExternalConfigFileEdit() throws {
        let suite = "dev.openhere.test.\(UUID().uuidString)"
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let configFile = tempDir.appendingPathComponent("config.json")
        defer {
            UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: tempDir)
        }

        let store = ConfigStore(suiteName: suite, mirrorToConfigFile: true, configFileURL: configFile)
        var initial = OpenHereConfig()
        initial.defaultTerminalID = "rex"
        store.saveConfig(initial)

        // Simulate external edit of ~/.config/openhere/config.json with a newer mtime
        var edited = initial
        edited.customLaunchers.append(
            Launcher(id: "agent-mybot", name: "MyBot", category: .agent, cliBinary: "mybot", isBuiltin: false)
        )
        let data = try JSONEncoder().encode(edited)
        try data.write(to: configFile)
        let future = Date().addingTimeInterval(5)
        try FileManager.default.setAttributes([.modificationDate: future], ofItemAtPath: configFile.path)

        let reloaded = store.loadConfig()
        XCTAssertEqual(reloaded.customLaunchers.count, 1)
        XCTAssertEqual(reloaded.customLaunchers.first?.id, "agent-mybot")
    }

    func testOfficialAgentIconLookupKeysAndBundledAssets() {
        let custom = Launcher(
            id: "agent-grok-4",
            name: "Grok 4",
            category: .agent,
            cliBinary: "/Users/test/.local/bin/grok",
            commandTemplate: "grok --model grok-4",
            isBuiltin: false
        )
        XCTAssertEqual(LauncherIconResolver.iconLookupKeys(for: custom), ["agent-grok-4", "grok"])

        // Verify every built-in AI agent has an official @1x and @2x asset in Resources/AgentIcons
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let iconsDir = repoRoot.appendingPathComponent("Resources/AgentIcons")
        let fm = FileManager.default
        for agent in BuiltinRegistry.agents {
            let color1x = iconsDir.appendingPathComponent("agent-\(agent.id).png").path
            let color2x = iconsDir.appendingPathComponent("agent-\(agent.id)@2x.png").path
            let tmpl1x = iconsDir.appendingPathComponent("agent-\(agent.id)Template.png").path
            let tmpl2x = iconsDir.appendingPathComponent("agent-\(agent.id)Template@2x.png").path
            let hasColor = fm.fileExists(atPath: color1x) && fm.fileExists(atPath: color2x)
            let hasTmpl = fm.fileExists(atPath: tmpl1x) && fm.fileExists(atPath: tmpl2x)
            XCTAssertTrue(hasColor || hasTmpl, "Missing official icon assets for agent '\(agent.id)'")
        }
    }

    func testApplyMenuImageSetsVisiblePreferenceOnMacOS27Plus() {
        let item = NSMenuItem(title: "Claude Code", action: nil, keyEquivalent: "")
        let img = NSImage(size: NSSize(width: 16, height: 16))
        LauncherIconResolver.applyMenuImage(img, to: item)
        XCTAssertNotNil(item.image)

        let getter = Selector(("preferredImageVisibility"))
        if item.responds(to: getter) {
            let value = item.value(forKey: "preferredImageVisibility") as? Int
            XCTAssertEqual(value, 1, "Expected NSMenuItemImageVisibilityVisible (1) on macOS 27+")
        }

        LauncherIconResolver.applyMenuImage(nil, to: item)
        XCTAssertNil(item.image)
    }

    func testEnglishAndChineseLocalization() {
        XCTAssertFalse(L10n.isChinese(for: .english))
        XCTAssertTrue(L10n.isChinese(for: .chineseSimplified))
        XCTAssertEqual(L10n.openIn("Rex", language: .english), "Open in Rex")
        XCTAssertEqual(L10n.openIn("Rex", language: .chineseSimplified), "在 Rex 中打开")
        XCTAssertEqual(L10n.openAIAgent(.english), "Open AI Agent")
        XCTAssertEqual(L10n.openAIAgent(.chineseSimplified), "打开 AI Agent")
        XCTAssertEqual(L10n.settingsWindowTitle(.english), "OpenHere Settings")
        XCTAssertEqual(L10n.settingsWindowTitle(.chineseSimplified), "OpenHere 设置")
        XCTAssertEqual(RexLaunchMode.appNative.localizedName(for: .english), "Rex App (Native)")
        XCTAssertEqual(RexLaunchMode.appNative.localizedName(for: .chineseSimplified), "Rex 原生打开 (推荐)")
    }

    func testLaunchAgentManagerLegacyCleanupAndHelpers() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let plistURL = tempDir.appendingPathComponent("Library/LaunchAgents/dev.openhere.app.plist")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        XCTAssertFalse(LaunchAgentManager.hasLegacyPlist(plistURL: plistURL))
        try FileManager.default.createDirectory(at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("legacy".utf8).write(to: plistURL)
        XCTAssertTrue(LaunchAgentManager.hasLegacyPlist(plistURL: plistURL))

        try LaunchAgentManager.removeLegacyPlist(plistURL: plistURL)
        XCTAssertFalse(LaunchAgentManager.hasLegacyPlist(plistURL: plistURL))

        XCTAssertEqual(
            LaunchAgentManager.appExecutablePath(preferredPath: "/Users/test/Applications/OpenHere.app"),
            "/Users/test/Applications/OpenHere.app/Contents/MacOS/OpenHere"
        )
        XCTAssertTrue(LoginItemStatus.enabled.isEnabled)
        XCTAssertFalse(LoginItemStatus.notRegistered.isEnabled)
        XCTAssertFalse(LoginItemStatus.requiresApproval.isEnabled)
        XCTAssertEqual(
            LaunchAgentManager.currentStatus(appPath: "/nonexistent/OpenHere.app"),
            .unavailable
        )
    }

    func testShorthandURLDefaultsToActiveFinderAndDefaultTerminal() {
        XCTAssertEqual(
            OpenHereAction.from(url: URL(string: "openhere://launch")!),
            .launch(launcherID: "default-terminal", path: OpenHereConstants.activeFinderSentinel)
        )
        XCTAssertEqual(
            OpenHereAction.from(url: URL(string: "openhere://launch?id=claude")!),
            .launch(launcherID: "claude", path: OpenHereConstants.activeFinderSentinel)
        )
        XCTAssertEqual(
            OpenHereAction.from(url: URL(string: "openhere://new-file")!),
            .newFile(directory: OpenHereConstants.activeFinderSentinel)
        )
        XCTAssertEqual(
            OpenHereAction.from(url: URL(string: "openhere://copy-path")!),
            .copyPath(path: OpenHereConstants.activeFinderSentinel)
        )
    }

    func testBundledAgentIconFileResolution() {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let iconsDir = repoRoot.appendingPathComponent("Resources/AgentIcons")

        let claude = BuiltinRegistry.agents.first(where: { $0.id == "claude" })!
        let claudeIcon = LauncherIconResolver.bundledAgentIconFile(for: claude, inResourcesDirectory: iconsDir)
        XCTAssertEqual(claudeIcon?.isTemplate, false)
        XCTAssertTrue(claudeIcon?.path.hasSuffix("agent-claude@2x.png") == true)

        let grok = BuiltinRegistry.agents.first(where: { $0.id == "grok" })!
        let grokIcon = LauncherIconResolver.bundledAgentIconFile(for: grok, inResourcesDirectory: iconsDir)
        XCTAssertEqual(grokIcon?.isTemplate, true)
        XCTAssertTrue(grokIcon?.path.hasSuffix("agent-grokTemplate@2x.png") == true)
    }
}
