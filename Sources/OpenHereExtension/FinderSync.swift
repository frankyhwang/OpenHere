import AppKit
import FinderSync
import Foundation
import OSLog
import OpenHereCore

private enum MenuPayload {
    case launch(launcherID: String, path: String)
    case newFile(directory: String)
    case copyPath(path: String)
    case copyName(path: String)
    case goToParent(directory: String)
    case openSettings
}

@objc(OpenHereFinderSync)
final class OpenHereFinderSync: FIFinderSync {
    private let configStore = ConfigStore(suiteName: OpenHereConstants.appBundleID, mirrorToConfigFile: false)
    private let logger = Logger(subsystem: OpenHereConstants.extensionBundleID, category: "FinderSync")

    // FinderSync does NOT serialize NSMenuItem.representedObject across XPC.
    // We store payloads keyed by NSMenuItem.tag (with title fallback) instead.
    private var payloadsByTag: [Int: MenuPayload] = [:]
    private var payloadsByTitle: [String: MenuPayload] = [:]
    private var nextTag: Int = 100
    private var lastDirectLaunchAt: Date = .distantPast

    override init() {
        super.init()
        updateMonitoredDirectories()
        logger.notice("OpenHereFinderSync initialized")
    }

    private func updateMonitoredDirectories() {
        // Non-overlapping root URL monitors local filesystem and mounted volumes under /Volumes.
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
    }

    // MARK: - Finder Toolbar Button

    override var toolbarItemName: String {
        "OpenHere"
    }

    override var toolbarItemToolTip: String {
        let config = configStore.loadConfig()
        return config.toolbarClickMode == .directTerminal
            ? L10n.toolbarTooltipDirect(config.language)
            : L10n.toolbarTooltip(config.language)
    }

    override var toolbarItemImage: NSImage {
        let bundle = Bundle(for: OpenHereFinderSync.self)
        if let img = bundle.image(forResource: "ToolbarIcon") {
            img.isTemplate = false
            img.size = NSSize(width: 22, height: 22)
            return img
        }
        if let img = bundle.image(forResource: "AppIcon") {
            img.isTemplate = false
            img.size = NSSize(width: 22, height: 22)
            return img
        }
        if let img = NSImage(systemSymbolName: "terminal.fill", accessibilityDescription: "OpenHere") {
            img.isTemplate = true
            return img
        }
        return NSImage(named: NSImage.actionTemplateName) ?? NSImage()
    }

    // MARK: - Context & Toolbar Menus

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        switch menuKind {
        case .contextualMenuForContainer, .contextualMenuForItems, .toolbarItemMenu:
            break
        default:
            return nil
        }

        let config = configStore.loadConfig()
        let detected = configStore.loadDetectedLaunchers() ?? BuiltinRegistry.detectInstalled(config: config)
        let resolvedURL = resolveTargetURL(for: menuKind)

        // For context menus, require a valid target URL.
        // For the Finder toolbar button, NEVER return nil: if Finder is on Recents / iCloud Drive /
        // cloud File Provider where targetedURL() is nil, pass activeFinderSentinel so the host app
        // resolves the active Finder directory via FinderBridge.
        let targetPath: String
        let folderPath: String
        if let resolvedURL {
            targetPath = resolvedURL.path
            folderPath = LaunchCommandBuilder.directoryForPath(targetPath)
        } else if menuKind == .toolbarItemMenu {
            targetPath = OpenHereConstants.activeFinderSentinel
            folderPath = OpenHereConstants.activeFinderSentinel
        } else {
            return nil
        }

        logger.debug("Building menu kind=\(menuKind.rawValue, privacy: .public) path=\(targetPath, privacy: .public)")

        if menuKind == .toolbarItemMenu {
            let optionHeld = isOptionKeyPressed()
            let shouldDirectLaunch = (config.toolbarClickMode == .directTerminal && !optionHeld)
                || (config.toolbarClickMode == .showMenu && optionHeld)

            if shouldDirectLaunch {
                let now = Date()
                if now.timeIntervalSince(lastDirectLaunchAt) > 0.35 {
                    lastDirectLaunchAt = now
                    dispatch(.launch(launcherID: "default-terminal", path: folderPath))
                }
                return nil
            }
        }

        // Reset payload tables for this menu invocation
        payloadsByTag.removeAll(keepingCapacity: true)
        payloadsByTitle.removeAll(keepingCapacity: true)
        nextTag = 100

        let menu = NSMenu(title: "OpenHere")
        let items = buildMenuItems(
            config: config,
            detected: detected,
            path: targetPath,
            folderPath: folderPath,
            menuKind: menuKind
        )

        if config.menu.collapseIntoSubmenu && menuKind != .toolbarItemMenu {
            let submenu = NSMenu(title: "OpenHere")
            for item in items { submenu.addItem(item) }
            let rootItem = NSMenuItem(title: "OpenHere", action: nil, keyEquivalent: "")
            if config.menu.showMenuIcons {
                if let icon = Bundle(for: OpenHereFinderSync.self).image(forResource: "MenuBarIcon") {
                    icon.isTemplate = false
                    icon.size = NSSize(width: 16, height: 16)
                    LauncherIconResolver.applyMenuImage(icon, to: rootItem)
                } else {
                    LauncherIconResolver.applyMenuImage(symbolIcon("terminal.fill"), to: rootItem)
                }
            }
            rootItem.submenu = submenu
            menu.addItem(rootItem)
        } else {
            for item in items { menu.addItem(item) }
        }

        return menu
    }

    private func resolveTargetURL(for menuKind: FIMenuKind) -> URL? {
        let controller = FIFinderSyncController.default()
        let selected = controller.selectedItemURLs() ?? []
        let container = controller.targetedURL()

        switch menuKind {
        case .contextualMenuForItems:
            return selected.first ?? container
        case .toolbarItemMenu:
            if selected.count == 1, let only = selected.first {
                var isDir: ObjCBool = false
                if FileManager.default.fileExists(atPath: only.path, isDirectory: &isDir), isDir.boolValue {
                    return only
                }
            }
            return container ?? selected.first
        case .contextualMenuForContainer:
            return container ?? selected.first
        default:
            return container
        }
    }

    private func registerItem(
        title: String,
        action: Selector,
        payload: MenuPayload,
        image: NSImage? = nil
    ) -> NSMenuItem {
        let tag = nextTag
        nextTag += 1
        payloadsByTag[tag] = payload
        payloadsByTitle[title] = payload

        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.tag = tag
        LauncherIconResolver.applyMenuImage(image, to: item)
        return item
    }

    private func buildMenuItems(
        config: OpenHereConfig,
        detected: [DetectedLauncher],
        path: String,
        folderPath: String,
        menuKind: FIMenuKind
    ) -> [NSMenuItem] {
        var result: [NSMenuItem] = []
        let showIcons = config.menu.showMenuIcons
        let lang = config.language

        let enabledTerminals = detected.filter { $0.launcher.category == .terminal && config.isLauncherEnabled($0.id) }
        let enabledEditors = detected.filter { $0.launcher.category == .editor && config.isLauncherEnabled($0.id) }
        let enabledAgents = detected.filter { $0.launcher.category == .agent && config.isLauncherEnabled($0.id) }
        let enabledCustom = detected.filter { $0.launcher.category == .custom && config.isLauncherEnabled($0.id) }

        // 1. Quick 1-click Default Terminal
        if config.menu.showQuickDefaultTerminal,
           let defTerm = BuiltinRegistry.effectiveDefaultTerminal(config: config, detected: detected) {
            result.append(makeLaunchItem(
                title: L10n.openIn(defTerm.launcher.name, language: lang),
                launcher: defTerm,
                path: folderPath,
                showIcon: showIcons
            ))
        }

        // 2. Multi-Terminal Submenu
        if config.menu.showTerminalsSubmenu && !enabledTerminals.isEmpty {
            let sub = NSMenu(title: L10n.openTerminal(lang))
            for term in enabledTerminals {
                sub.addItem(makeLaunchItem(
                    title: term.launcher.name,
                    launcher: term,
                    path: folderPath,
                    showIcon: showIcons
                ))
            }
            let parent = NSMenuItem(title: L10n.openTerminal(lang), action: nil, keyEquivalent: "")
            if showIcons { LauncherIconResolver.applyMenuImage(symbolIcon("terminal"), to: parent) }
            parent.submenu = sub
            result.append(parent)
        }

        // 3. Editors & IDEs Submenu
        if config.menu.showEditorsSubmenu && !enabledEditors.isEmpty {
            let sub = NSMenu(title: L10n.openWithEditor(lang))
            for editor in enabledEditors {
                sub.addItem(makeLaunchItem(
                    title: editor.launcher.name,
                    launcher: editor,
                    path: path,
                    showIcon: showIcons
                ))
            }
            let parent = NSMenuItem(title: L10n.openWithEditor(lang), action: nil, keyEquivalent: "")
            if showIcons { LauncherIconResolver.applyMenuImage(symbolIcon("chevron.left.forwardslash.chevron.right"), to: parent) }
            parent.submenu = sub
            result.append(parent)
        }

        // 4. CLI AI Agents Submenu
        if config.menu.showAgentsSubmenu && !enabledAgents.isEmpty {
            let sub = NSMenu(title: L10n.openAIAgent(lang))
            for agent in enabledAgents {
                sub.addItem(makeLaunchItem(
                    title: agent.launcher.name,
                    launcher: agent,
                    path: folderPath,
                    showIcon: showIcons
                ))
            }
            let parent = NSMenuItem(title: L10n.openAIAgent(lang), action: nil, keyEquivalent: "")
            if showIcons { LauncherIconResolver.applyMenuImage(symbolIcon("sparkles"), to: parent) }
            parent.submenu = sub
            result.append(parent)
        }

        // 5. Custom Launchers
        for custom in enabledCustom {
            result.append(makeLaunchItem(
                title: custom.launcher.name,
                launcher: custom,
                path: path,
                showIcon: showIcons
            ))
        }

        // 6. Productivity Utilities
        var utilityItems: [NSMenuItem] = []

        if config.menu.showNewFile {
            utilityItems.append(registerItem(
                title: L10n.newFile(lang),
                action: #selector(handleMenuAction(_:)),
                payload: .newFile(directory: folderPath),
                image: showIcons ? symbolIcon("doc.badge.plus") : nil
            ))
        }

        if config.menu.showCopyPath {
            utilityItems.append(registerItem(
                title: L10n.copyPath(lang),
                action: #selector(handleMenuAction(_:)),
                payload: .copyPath(path: path),
                image: showIcons ? symbolIcon("doc.on.clipboard") : nil
            ))
        }

        if config.menu.showCopyName {
            utilityItems.append(registerItem(
                title: L10n.copyName(lang),
                action: #selector(handleMenuAction(_:)),
                payload: .copyName(path: path),
                image: showIcons ? symbolIcon("textformat") : nil
            ))
        }

        if config.menu.showGoToParent && menuKind != .contextualMenuForItems {
            let canGoParent: Bool
            if folderPath == OpenHereConstants.activeFinderSentinel {
                canGoParent = true
            } else {
                let parentURL = URL(fileURLWithPath: folderPath).deletingLastPathComponent()
                canGoParent = parentURL.path != folderPath
            }
            if canGoParent {
                utilityItems.append(registerItem(
                    title: L10n.goToParent(lang),
                    action: #selector(handleMenuAction(_:)),
                    payload: .goToParent(directory: folderPath),
                    image: showIcons ? symbolIcon("arrow.up.folder") : nil
                ))
            }
        }

        if !utilityItems.isEmpty {
            if menuKind == .toolbarItemMenu && !result.isEmpty {
                result.append(.separator())
            }
            result.append(contentsOf: utilityItems)
        }

        if menuKind == .toolbarItemMenu {
            result.append(.separator())
            result.append(registerItem(
                title: L10n.finderSettings(lang),
                action: #selector(handleMenuAction(_:)),
                payload: .openSettings,
                image: showIcons ? symbolIcon("gearshape") : nil
            ))
        }

        return result
    }

    private func makeLaunchItem(
        title: String,
        launcher: DetectedLauncher,
        path: String,
        showIcon: Bool
    ) -> NSMenuItem {
        let icon: NSImage? = showIcon
            ? LauncherIconResolver.icon(for: launcher, in: Bundle(for: OpenHereFinderSync.self), size: 16)
            : nil
        return registerItem(
            title: title,
            action: #selector(handleMenuAction(_:)),
            payload: .launch(launcherID: launcher.id, path: path),
            image: icon
        )
    }

    private func symbolIcon(_ name: String) -> NSImage? {
        let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)
        img?.isTemplate = true
        return img
    }

    // MARK: - Unified Action Dispatcher

    @objc private func handleMenuAction(_ sender: NSMenuItem) {
        guard let payload = payloadsByTag[sender.tag] ?? payloadsByTitle[sender.title] else {
            logger.error("No payload found for tag=\(sender.tag, privacy: .public) title=\(sender.title, privacy: .public)")
            return
        }

        switch payload {
        case let .launch(launcherID, path):
            dispatch(.launch(launcherID: launcherID, path: path))

        case let .newFile(directory):
            dispatch(.newFile(directory: directory))

        case let .goToParent(directory):
            dispatch(.openParent(directory: directory))

        case .openSettings:
            dispatch(.openSettings)

        case let .copyPath(path):
            let selected = FIFinderSyncController.default().selectedItemURLs() ?? []
            if selected.count > 1 {
                copyToClipboard(selected.map(\.path).joined(separator: "\n"))
            } else if path != OpenHereConstants.activeFinderSentinel {
                copyToClipboard(path)
            } else {
                dispatch(.copyPath(path: path))
            }

        case let .copyName(path):
            let selected = FIFinderSyncController.default().selectedItemURLs() ?? []
            if selected.count > 1 {
                copyToClipboard(selected.map(\.lastPathComponent).joined(separator: "\n"))
            } else if path != OpenHereConstants.activeFinderSentinel {
                copyToClipboard((path as NSString).lastPathComponent)
            } else {
                dispatch(.copyName(path: path))
            }
        }
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func isOptionKeyPressed() -> Bool {
        if NSEvent.modifierFlags.contains(.option) {
            return true
        }
        return CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate)
    }

    private func dispatch(_ action: OpenHereAction) {
        guard let url = action.toURL() else { return }
        logger.debug("Dispatching URL: \(url.absoluteString, privacy: .public)")
        NSWorkspace.shared.open(url)
    }
}
