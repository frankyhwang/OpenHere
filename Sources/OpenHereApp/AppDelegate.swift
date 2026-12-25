import AppKit
import Carbon.HIToolbox
import OpenHereCore
import SwiftUI

private var globalHotKeyHandlerRef: EventHandlerRef?
private var globalHotKeyRef: EventHotKeyRef?

private func hotKeyCallback(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    DispatchQueue.main.async {
        AppDelegate.shared?.handleGlobalHotKey()
    }
    return noErr
}

@main
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static weak var shared: AppDelegate?

    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var newFileWindow: NSWindow?
    private let settingsViewModel = SettingsViewModel()
    private var launchedViaURL = false
    private var lastAutoScanAt: Date = .distantPast

    static func main() {
        if let flagIndex = CommandLine.arguments.firstIndex(of: LaunchAgentManager.helperFlag),
           flagIndex + 1 < CommandLine.arguments.count {
            let cmd = CommandLine.arguments[flagIndex + 1]
            Foundation.exit(LaunchAgentManager.handleAppHelperCommand(cmd))
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        var config = ConfigStore.shared.loadConfig()
        reconcileLaunchAtLoginOnStartup(&config)
        ConfigStore.shared.saveConfig(config)
        ConfigStore.shared.refreshDetectedLaunchers(config: config)

        applyMenuBarSetting(config)
        applyGlobalHotKeySetting(config)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(configDidChange),
            name: .openHereConfigDidChange,
            object: nil
        )

        if CommandLine.arguments.contains("--settings") {
            openSettingsWindow()
        } else if !launchedViaURL && !config.showInMenuBar {
            openSettingsWindow()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettingsWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        launchedViaURL = true
        for url in urls {
            handleActionURL(url)
        }
    }

    @objc private func handleURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: urlString) else { return }
        launchedViaURL = true
        handleActionURL(url)
    }

    private func resolveActionPath(_ rawPath: String, preferDirectory: Bool = false) -> String {
        guard rawPath == OpenHereConstants.activeFinderSentinel else {
            return rawPath
        }
        if preferDirectory {
            return FinderBridge.activeFinderDirectory() ?? NSHomeDirectory()
        }
        return FinderBridge.activeFinderTargetPath()
            ?? FinderBridge.activeFinderDirectory()
            ?? NSHomeDirectory()
    }

    private func handleActionURL(_ url: URL) {
        guard let action = OpenHereAction.from(url: url) else { return }
        switch action {
        case let .launch(launcherID, path):
            let resolved = resolveActionPath(path, preferDirectory: false)
            LauncherExecutor.shared.execute(launcherID: launcherID, targetPath: resolved)
        case let .newFile(directory):
            let resolved = resolveActionPath(directory, preferDirectory: true)
            showNewFileWindow(in: resolved)
        case let .openParent(directory):
            let resolved = resolveActionPath(directory, preferDirectory: true)
            LauncherExecutor.shared.openParentFolder(of: resolved)
        case let .copyPath(path):
            let resolved = resolveActionPath(path, preferDirectory: false)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(resolved, forType: .string)
        case let .copyName(path):
            let resolved = resolveActionPath(path, preferDirectory: false)
            let name = (resolved as NSString).lastPathComponent
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(name, forType: .string)
        case .openSettings:
            openSettingsWindow()
        case .refresh:
            settingsViewModel.refresh()
            configDidChange()
        }
    }

    @objc private func configDidChange() {
        let config = ConfigStore.shared.loadConfig()
        applyMenuBarSetting(config)
        applyGlobalHotKeySetting(config)
        settingsWindow?.title = L10n.settingsWindowTitle(config.language)
    }

    private func reconcileLaunchAtLoginOnStartup(_ config: inout OpenHereConfig) {
        let hadLegacy = LaunchAgentManager.hasLegacyPlist()
        if hadLegacy {
            try? LaunchAgentManager.removeLegacyPlist()
            if config.launchAtLogin {
                try? LaunchAgentManager.setEnabled(true)
            }
            return
        }

        let liveStatus = LaunchAgentManager.currentStatus()
        switch liveStatus {
        case .notFound:
            if config.launchAtLogin {
                try? LaunchAgentManager.setEnabled(true)
            }
        case .enabled:
            config.launchAtLogin = true
        case .notRegistered, .requiresApproval:
            config.launchAtLogin = false
        case .unavailable:
            break
        }
    }

    // MARK: - Menu Bar

    private func applyMenuBarSetting(_ config: OpenHereConfig) {
        if config.showInMenuBar {
            if statusItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                if let button = item.button {
                    if let img = Bundle.main.image(forResource: "MenuBarIcon") ?? Bundle.main.image(forResource: "AppIcon") {
                        img.isTemplate = false
                        img.size = NSSize(width: 18, height: 18)
                        button.image = img
                    } else if let fallback = NSImage(systemSymbolName: "terminal.fill", accessibilityDescription: "OpenHere") {
                        fallback.isTemplate = true
                        button.image = fallback
                    }
                    button.toolTip = L10n.menuBarTooltip(config.language)
                }
                let menu = NSMenu()
                menu.delegate = self
                item.menu = menu
                statusItem = item
            } else {
                statusItem?.button?.toolTip = L10n.menuBarTooltip(config.language)
            }
        } else if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let config = ConfigStore.shared.loadConfig()
        let lang = config.language
        let detected: [DetectedLauncher]
        let now = Date()
        if now.timeIntervalSince(lastAutoScanAt) > 10 {
            lastAutoScanAt = now
            detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        } else {
            detected = ConfigStore.shared.loadDetectedLaunchers() ?? ConfigStore.shared.refreshDetectedLaunchers(config: config)
        }
        let activeDir = FinderBridge.activeFinderDirectory() ?? NSHomeDirectory()
        let displayDir = (activeDir as NSString).abbreviatingWithTildeInPath

        let header = NSMenuItem(title: L10n.finderPathHeader(displayDir, language: lang), action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let enabledTerminals = detected.filter { $0.launcher.category == .terminal && config.isLauncherEnabled($0.id) }
        let enabledEditors = detected.filter { $0.launcher.category == .editor && config.isLauncherEnabled($0.id) }
        let enabledAgents = detected.filter { $0.launcher.category == .agent && config.isLauncherEnabled($0.id) }
        let enabledCustom = detected.filter { $0.launcher.category == .custom && config.isLauncherEnabled($0.id) }

        let showIcons = config.menu.showMenuIcons

        if let defTerm = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected) {
            let item = makeLaunchMenuItem(
                title: L10n.openIn(defTerm.launcher.name, language: lang),
                launcher: defTerm,
                path: activeDir,
                keyEquivalent: "t",
                showIcon: showIcons
            )
            menu.addItem(item)
        }

        if !enabledTerminals.isEmpty {
            let sub = NSMenu()
            for term in enabledTerminals {
                sub.addItem(makeLaunchMenuItem(title: term.launcher.name, launcher: term, path: activeDir, showIcon: showIcons))
            }
            let parent = NSMenuItem(title: L10n.openTerminal(lang), action: nil, keyEquivalent: "")
            if showIcons {
                LauncherIconResolver.applyMenuImage(NSImage(systemSymbolName: "terminal", accessibilityDescription: nil), to: parent)
            }
            parent.submenu = sub
            menu.addItem(parent)
        }

        if !enabledEditors.isEmpty {
            let sub = NSMenu()
            for ed in enabledEditors {
                sub.addItem(makeLaunchMenuItem(title: ed.launcher.name, launcher: ed, path: activeDir, showIcon: showIcons))
            }
            let parent = NSMenuItem(title: L10n.openWithEditor(lang), action: nil, keyEquivalent: "")
            if showIcons {
                LauncherIconResolver.applyMenuImage(NSImage(systemSymbolName: "chevron.left.forwardslash.chevron.right", accessibilityDescription: nil), to: parent)
            }
            parent.submenu = sub
            menu.addItem(parent)
        }

        if !enabledAgents.isEmpty {
            let sub = NSMenu()
            for agent in enabledAgents {
                sub.addItem(makeLaunchMenuItem(title: agent.launcher.name, launcher: agent, path: activeDir, showIcon: showIcons))
            }
            let parent = NSMenuItem(title: L10n.openAIAgent(lang), action: nil, keyEquivalent: "")
            if showIcons {
                LauncherIconResolver.applyMenuImage(NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil), to: parent)
            }
            parent.submenu = sub
            menu.addItem(parent)
        }

        if !enabledCustom.isEmpty {
            menu.addItem(.separator())
            for custom in enabledCustom {
                menu.addItem(makeLaunchMenuItem(title: custom.launcher.name, launcher: custom, path: activeDir, showIcon: showIcons))
            }
        }

        menu.addItem(.separator())

        let newFileItem = NSMenuItem(title: L10n.newFileHere(lang), action: #selector(menuNewFile(_:)), keyEquivalent: "n")
        newFileItem.target = self
        newFileItem.representedObject = activeDir
        if showIcons {
            LauncherIconResolver.applyMenuImage(NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil), to: newFileItem)
        }
        menu.addItem(newFileItem)

        let copyItem = NSMenuItem(title: L10n.copyActiveFolderPath(lang), action: #selector(menuCopyPath(_:)), keyEquivalent: "c")
        copyItem.target = self
        copyItem.representedObject = activeDir
        if showIcons {
            LauncherIconResolver.applyMenuImage(NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: nil), to: copyItem)
        }
        menu.addItem(copyItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: L10n.menuBarSettings(lang), action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: L10n.quitOpenHere(lang), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func makeLaunchMenuItem(
        title: String,
        launcher: DetectedLauncher,
        path: String,
        keyEquivalent: String = "",
        showIcon: Bool = true
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(menuLaunch(_:)), keyEquivalent: keyEquivalent)
        item.target = self
        item.representedObject = [launcher.id, path]
        if showIcon {
            LauncherIconResolver.applyMenuImage(
                LauncherIconResolver.icon(for: launcher, in: .main, size: 16),
                to: item
            )
        }
        return item
    }

    @objc private func menuLaunch(_ sender: NSMenuItem) {
        guard let payload = sender.representedObject as? [String], payload.count == 2 else { return }
        LauncherExecutor.shared.execute(launcherID: payload[0], targetPath: payload[1])
    }

    @objc private func menuNewFile(_ sender: NSMenuItem) {
        guard let dir = sender.representedObject as? String else { return }
        showNewFileWindow(in: dir)
    }

    @objc private func menuCopyPath(_ sender: NSMenuItem) {
        guard let path = sender.representedObject as? String else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(path, forType: .string)
    }

    @objc private func menuOpenSettings() {
        openSettingsWindow()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    // MARK: - Global Hotkey (⌥⌘T)

    private func applyGlobalHotKeySetting(_ config: OpenHereConfig) {
        if let ref = globalHotKeyRef {
            UnregisterEventHotKey(ref)
            globalHotKeyRef = nil
        }
        guard config.enableGlobalHotkey else { return }

        if globalHotKeyHandlerRef == nil {
            var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(
                GetApplicationEventTarget(),
                hotKeyCallback,
                1,
                &eventType,
                nil,
                &globalHotKeyHandlerRef
            )
        }

        let hotKeyID = EventHotKeyID(signature: OSType(0x4F504852), id: 1) // 'OPHR'
        let modifiers = UInt32(optionKey | cmdKey)
        RegisterEventHotKey(UInt32(kVK_ANSI_T), modifiers, hotKeyID, GetApplicationEventTarget(), 0, &globalHotKeyRef)
    }

    func handleGlobalHotKey() {
        let dir = FinderBridge.activeFinderDirectory() ?? NSHomeDirectory()
        LauncherExecutor.shared.execute(launcherID: "default-terminal", targetPath: dir)
    }

    // MARK: - Windows

    func openSettingsWindow() {
        settingsViewModel.refresh()
        let title = L10n.settingsWindowTitle(settingsViewModel.config.language)
        if let existing = settingsWindow {
            existing.title = title
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = SettingsView(vm: settingsViewModel)
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        settingsWindow = window

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showNewFileWindow(in directory: String) {
        let config = ConfigStore.shared.loadConfig()
        newFileWindow?.close()

        let view = NewFileSheetView(
            directory: directory,
            templates: config.newFileTemplates,
            language: config.language
        ) { [weak self] in
            self?.newFileWindow?.close()
            self?.newFileWindow = nil
        }
        let hosting = NSHostingController(rootView: view)
        let panel = NSPanel(contentViewController: hosting)
        panel.title = L10n.newFileWindowTitle(config.language)
        panel.styleMask = [.titled, .closable, .utilityWindow]
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.center()
        newFileWindow = panel

        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
