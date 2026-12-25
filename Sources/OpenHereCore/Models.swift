import Foundation

public enum OpenHereConstants {
    public static let appName = "OpenHere"
    public static let appBundleID = "dev.openhere.app"
    public static let extensionBundleID = "dev.openhere.app.extension"
    public static let urlScheme = "openhere"
    public static let version = "0.2.7"
    public static let configDefaultsKey = "OpenHereConfigJSON"
    public static let cachedAppsDefaultsKey = "OpenHereDetectedAppsJSON"
    public static let configFileMTimeKey = "OpenHereConfigFileMTime"
    public static let activeFinderSentinel = "__OPENHERE_ACTIVE_FINDER__"
}

public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    case system = "system"
    case english = "en"
    case chineseSimplified = "zh-Hans"

    public func localizedName(in displayLanguage: AppLanguage) -> String {
        switch self {
        case .system:
            return L10n.isChinese(for: displayLanguage) ? "跟随系统" : "Follow System"
        case .english:
            return "English"
        case .chineseSimplified:
            return "简体中文"
        }
    }
}

public enum LauncherCategory: String, Codable, CaseIterable, Sendable {
    case terminal
    case editor
    case agent
    case custom

    public func localizedName(for language: AppLanguage) -> String {
        let zh = L10n.isChinese(for: language)
        switch self {
        case .terminal: return zh ? "终端" : "Terminal"
        case .editor: return zh ? "编辑器" : "Editor"
        case .agent: return "AI Agent"
        case .custom: return zh ? "自定义命令" : "Custom Action"
        }
    }
}

public enum RexLaunchMode: String, Codable, CaseIterable, Sendable {
    case appNative = "app_native"
    case newSession = "new_session"
    case newWindow = "new_window"

    public var displayName: String {
        localizedName(for: .english)
    }

    public func localizedName(for language: AppLanguage) -> String {
        let zh = L10n.isChinese(for: language)
        switch self {
        case .appNative:
            return zh ? "Rex 原生打开 (推荐)" : "Rex App (Native)"
        case .newSession:
            return zh ? "新建 Rex 会话 (rex new)" : "New Rex Session (rex new)"
        case .newWindow:
            return zh ? "新建 Rex 标签/窗口 (rex window new)" : "New Rex Tab/Window (rex window new)"
        }
    }
}

public enum ToolbarClickMode: String, Codable, CaseIterable, Sendable {
    case directTerminal = "direct"
    case showMenu = "menu"

    public var displayName: String {
        localizedName(for: .english)
    }

    public func localizedName(for language: AppLanguage) -> String {
        let zh = L10n.isChinese(for: language)
        switch self {
        case .directTerminal:
            return zh ? "直接打开默认终端（按住 ⌥ 点击展开菜单）" : "Open Default Terminal (⌥+Click for Menu)"
        case .showMenu:
            return zh ? "展开完整菜单（按住 ⌥ 点击打开终端）" : "Show Full Menu (⌥+Click for Terminal)"
        }
    }
}

public struct Launcher: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var category: LauncherCategory
    public var bundleID: String?
    public var appPath: String?
    public var cliBinary: String?
    public var commandTemplate: String?
    public var iconSymbol: String?
    public var isBuiltin: Bool

    public init(
        id: String,
        name: String,
        category: LauncherCategory,
        bundleID: String? = nil,
        appPath: String? = nil,
        cliBinary: String? = nil,
        commandTemplate: String? = nil,
        iconSymbol: String? = nil,
        isBuiltin: Bool = true
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.bundleID = bundleID
        self.appPath = appPath
        self.cliBinary = cliBinary
        self.commandTemplate = commandTemplate
        self.iconSymbol = iconSymbol
        self.isBuiltin = isBuiltin
    }
}

public struct DetectedLauncher: Codable, Identifiable, Hashable, Sendable {
    public var id: String { launcher.id }
    public var launcher: Launcher
    public var resolvedAppPath: String?
    public var resolvedCLIPath: String?

    public init(launcher: Launcher, resolvedAppPath: String? = nil, resolvedCLIPath: String? = nil) {
        self.launcher = launcher
        self.resolvedAppPath = resolvedAppPath
        self.resolvedCLIPath = resolvedCLIPath
    }

    public var isAvailable: Bool {
        resolvedAppPath != nil || resolvedCLIPath != nil || launcher.category == .custom || !launcher.isBuiltin
    }
}

public struct NewFileTemplate: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var defaultFilename: String
    public var content: String

    public init(id: String = UUID().uuidString, name: String, defaultFilename: String, content: String = "") {
        self.id = id
        self.name = name
        self.defaultFilename = defaultFilename
        self.content = content
    }

    public static let defaults: [NewFileTemplate] = [
        NewFileTemplate(id: "txt", name: "Plain Text", defaultFilename: "untitled.txt", content: ""),
        NewFileTemplate(id: "md", name: "Markdown", defaultFilename: "README.md", content: "# Title\n\n"),
        NewFileTemplate(id: "sh", name: "Shell Script", defaultFilename: "script.sh", content: "#!/usr/bin/env bash\nset -euo pipefail\n\n"),
        NewFileTemplate(id: "py", name: "Python", defaultFilename: "main.py", content: "#!/usr/bin/env python3\n\n"),
        NewFileTemplate(id: "json", name: "JSON", defaultFilename: "config.json", content: "{\n  \n}\n"),
        NewFileTemplate(id: "env", name: "Env File", defaultFilename: ".env", content: "")
    ]
}

public struct MenuOptions: Codable, Equatable, Sendable {
    public var collapseIntoSubmenu: Bool
    public var showQuickDefaultTerminal: Bool
    public var showTerminalsSubmenu: Bool
    public var showEditorsSubmenu: Bool
    public var showAgentsSubmenu: Bool
    public var showNewFile: Bool
    public var showCopyPath: Bool
    public var showCopyName: Bool
    public var showGoToParent: Bool
    public var showMenuIcons: Bool
    public var monitorExternalVolumes: Bool

    public init(
        collapseIntoSubmenu: Bool = false,
        showQuickDefaultTerminal: Bool = true,
        showTerminalsSubmenu: Bool = true,
        showEditorsSubmenu: Bool = true,
        showAgentsSubmenu: Bool = true,
        showNewFile: Bool = true,
        showCopyPath: Bool = true,
        showCopyName: Bool = false,
        showGoToParent: Bool = true,
        showMenuIcons: Bool = true,
        monitorExternalVolumes: Bool = true
    ) {
        self.collapseIntoSubmenu = collapseIntoSubmenu
        self.showQuickDefaultTerminal = showQuickDefaultTerminal
        self.showTerminalsSubmenu = showTerminalsSubmenu
        self.showEditorsSubmenu = showEditorsSubmenu
        self.showAgentsSubmenu = showAgentsSubmenu
        self.showNewFile = showNewFile
        self.showCopyPath = showCopyPath
        self.showCopyName = showCopyName
        self.showGoToParent = showGoToParent
        self.showMenuIcons = showMenuIcons
        self.monitorExternalVolumes = monitorExternalVolumes
    }
}

public struct OpenHereConfig: Codable, Equatable, Sendable {
    public var language: AppLanguage
    public var defaultTerminalID: String?
    public var agentHostTerminalID: String?
    public var rexLaunchMode: RexLaunchMode
    public var toolbarClickMode: ToolbarClickMode
    public var disabledLauncherIDs: [String]
    public var customLaunchers: [Launcher]
    public var menu: MenuOptions
    public var newFileTemplates: [NewFileTemplate]
    public var enableGlobalHotkey: Bool
    public var showInMenuBar: Bool
    public var launchAtLogin: Bool

    public init(
        language: AppLanguage = .system,
        defaultTerminalID: String? = nil,
        agentHostTerminalID: String? = nil,
        rexLaunchMode: RexLaunchMode = .appNative,
        toolbarClickMode: ToolbarClickMode = .directTerminal,
        disabledLauncherIDs: [String] = [],
        customLaunchers: [Launcher] = [],
        menu: MenuOptions = MenuOptions(),
        newFileTemplates: [NewFileTemplate] = NewFileTemplate.defaults,
        enableGlobalHotkey: Bool = true,
        showInMenuBar: Bool = true,
        launchAtLogin: Bool = true
    ) {
        self.language = language
        self.defaultTerminalID = defaultTerminalID
        self.agentHostTerminalID = agentHostTerminalID
        self.rexLaunchMode = rexLaunchMode
        self.toolbarClickMode = toolbarClickMode
        self.disabledLauncherIDs = disabledLauncherIDs
        self.customLaunchers = customLaunchers
        self.menu = menu
        self.newFileTemplates = newFileTemplates
        self.enableGlobalHotkey = enableGlobalHotkey
        self.showInMenuBar = showInMenuBar
        self.launchAtLogin = launchAtLogin
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.defaultTerminalID = try c.decodeIfPresent(String.self, forKey: .defaultTerminalID)
        self.agentHostTerminalID = try c.decodeIfPresent(String.self, forKey: .agentHostTerminalID)
        self.rexLaunchMode = try c.decodeIfPresent(RexLaunchMode.self, forKey: .rexLaunchMode) ?? .appNative
        self.toolbarClickMode = try c.decodeIfPresent(ToolbarClickMode.self, forKey: .toolbarClickMode) ?? .directTerminal
        self.disabledLauncherIDs = try c.decodeIfPresent([String].self, forKey: .disabledLauncherIDs) ?? []
        self.customLaunchers = try c.decodeIfPresent([Launcher].self, forKey: .customLaunchers) ?? []
        self.menu = try c.decodeIfPresent(MenuOptions.self, forKey: .menu) ?? MenuOptions()
        self.newFileTemplates = try c.decodeIfPresent([NewFileTemplate].self, forKey: .newFileTemplates) ?? NewFileTemplate.defaults
        self.enableGlobalHotkey = try c.decodeIfPresent(Bool.self, forKey: .enableGlobalHotkey) ?? true
        self.showInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showInMenuBar) ?? true
        self.launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? true
    }

    public func isLauncherEnabled(_ id: String) -> Bool {
        !disabledLauncherIDs.contains(id)
    }
}
