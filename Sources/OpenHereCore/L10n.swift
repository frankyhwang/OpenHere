import Foundation

public enum L10n {
    public static var isSystemChinese: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
    }

    public static func isChinese(for language: AppLanguage) -> Bool {
        switch language {
        case .system:
            return isSystemChinese
        case .english:
            return false
        case .chineseSimplified:
            return true
        }
    }

    public static func text(en: String, zh: String, language: AppLanguage = .system) -> String {
        isChinese(for: language) ? zh : en
    }

    // MARK: - Finder & Menu Bar Actions

    public static func openIn(_ appName: String, language: AppLanguage = .system) -> String {
        text(en: "Open in \(appName)", zh: "在 \(appName) 中打开", language: language)
    }

    public static func openTerminal(_ language: AppLanguage = .system) -> String {
        text(en: "Open Terminal", zh: "打开终端", language: language)
    }

    public static func openWithEditor(_ language: AppLanguage = .system) -> String {
        text(en: "Open With Editor", zh: "用编辑器打开", language: language)
    }

    public static func openAIAgent(_ language: AppLanguage = .system) -> String {
        text(en: "Open AI Agent", zh: "打开 AI Agent", language: language)
    }

    public static func newFile(_ language: AppLanguage = .system) -> String {
        text(en: "New File…", zh: "新建文件…", language: language)
    }

    public static func newFileHere(_ language: AppLanguage = .system) -> String {
        text(en: "New File Here…", zh: "在此新建文件…", language: language)
    }

    public static func copyPath(_ language: AppLanguage = .system) -> String {
        text(en: "Copy Path", zh: "复制路径", language: language)
    }

    public static func copyActiveFolderPath(_ language: AppLanguage = .system) -> String {
        text(en: "Copy Active Folder Path", zh: "复制当前文件夹路径", language: language)
    }

    public static func copyName(_ language: AppLanguage = .system) -> String {
        text(en: "Copy Name", zh: "复制名称", language: language)
    }

    public static func goToParent(_ language: AppLanguage = .system) -> String {
        text(en: "Go to Parent Folder", zh: "前往上级文件夹", language: language)
    }

    public static func finderSettings(_ language: AppLanguage = .system) -> String {
        text(en: "OpenHere Settings…", zh: "OpenHere 设置…", language: language)
    }

    public static func menuBarSettings(_ language: AppLanguage = .system) -> String {
        text(en: "Settings…", zh: "设置…", language: language)
    }

    public static func quitOpenHere(_ language: AppLanguage = .system) -> String {
        text(en: "Quit OpenHere", zh: "退出 OpenHere", language: language)
    }

    public static func finderPathHeader(_ displayDir: String, language: AppLanguage = .system) -> String {
        text(en: "Finder: \(displayDir)", zh: "访达：\(displayDir)", language: language)
    }

    public static func menuBarTooltip(_ language: AppLanguage = .system) -> String {
        text(
            en: "OpenHere — Open active Finder folder",
            zh: "OpenHere — 打开当前访达文件夹",
            language: language
        )
    }

    public static func toolbarTooltip(_ language: AppLanguage = .system) -> String {
        text(
            en: "Open current folder in terminal, editor, or AI agent",
            zh: "在终端、编辑器或 AI Agent 中打开当前目录",
            language: language
        )
    }

    public static func toolbarTooltipDirect(_ language: AppLanguage = .system) -> String {
        text(
            en: "Click to open default terminal · ⌥+Click for full menu",
            zh: "点击打开默认终端 · 按住 ⌥ 点击展开完整菜单",
            language: language
        )
    }

    // MARK: - Window Titles

    public static func settingsWindowTitle(_ language: AppLanguage = .system) -> String {
        text(en: "OpenHere Settings", zh: "OpenHere 设置", language: language)
    }

    public static func newFileWindowTitle(_ language: AppLanguage = .system) -> String {
        text(en: "New File", zh: "新建文件", language: language)
    }

    // MARK: - Settings Tabs

    public static func tabGeneral(_ language: AppLanguage = .system) -> String {
        text(en: "General", zh: "通用", language: language)
    }

    public static func tabAppsAndAgents(_ language: AppLanguage = .system) -> String {
        text(en: "Apps & Agents", zh: "应用与 Agent", language: language)
    }

    public static func tabCustom(_ language: AppLanguage = .system) -> String {
        text(en: "Custom", zh: "自定义", language: language)
    }

    public static func tabMenuAndFiles(_ language: AppLanguage = .system) -> String {
        text(en: "Menu & Files", zh: "菜单与文件", language: language)
    }

    // MARK: - General Tab

    public static func sectionFinderExtension(_ language: AppLanguage = .system) -> String {
        text(en: "Finder Extension", zh: "访达扩展", language: language)
    }

    public static func extensionActive(_ language: AppLanguage = .system) -> String {
        text(en: "Finder Extension is active", zh: "访达扩展已启用", language: language)
    }

    public static func extensionNotEnabled(_ language: AppLanguage = .system) -> String {
        text(en: "Finder Extension is not enabled", zh: "访达扩展未启用", language: language)
    }

    public static func buttonReregister(_ language: AppLanguage = .system) -> String {
        text(en: "Re-register", zh: "重新注册", language: language)
    }

    public static func buttonEnableNow(_ language: AppLanguage = .system) -> String {
        text(en: "Enable Now", zh: "立即启用", language: language)
    }

    public static func buttonSystemSettings(_ language: AppLanguage = .system) -> String {
        text(en: "System Settings", zh: "系统设置", language: language)
    }

    public static func statusExtensionEnabled(_ language: AppLanguage = .system) -> String {
        text(
            en: "Finder Extension enabled! Right-click in Finder or add OpenHere via View → Customize Toolbar.",
            zh: "访达扩展已启用！可在访达中右键使用，或通过「显示 → 自定义工具栏」添加 OpenHere 按钮。",
            language: language
        )
    }

    public static func statusExtensionNeedsManualEnable(_ language: AppLanguage = .system) -> String {
        text(
            en: "Please enable OpenHere in System Settings → General → Login Items & Extensions → Finder Extensions.",
            zh: "请在「系统设置 → 通用 → 登录项与扩展 → 访达扩展」中勾选启用 OpenHere。",
            language: language
        )
    }

    public static func sectionTerminalDefaults(_ language: AppLanguage = .system) -> String {
        text(en: "Terminal Defaults", zh: "终端默认项", language: language)
    }

    public static func pickerDefaultTerminal(_ language: AppLanguage = .system) -> String {
        text(en: "Default Terminal", zh: "默认终端", language: language)
    }

    public static func automaticFirstInstalled(_ language: AppLanguage = .system) -> String {
        text(en: "Automatic (First Installed)", zh: "自动（优先使用已安装的终端）", language: language)
    }

    public static func pickerRexLaunchMode(_ language: AppLanguage = .system) -> String {
        text(en: "Rex Launch Mode", zh: "Rex 启动方式", language: language)
    }

    public static func pickerToolbarClick(_ language: AppLanguage = .system) -> String {
        text(en: "Toolbar Button Click", zh: "工具栏按钮点击", language: language)
    }

    public static func pickerAgentHostTerminal(_ language: AppLanguage = .system) -> String {
        text(en: "AI Agent Host Terminal", zh: "AI Agent 宿主终端", language: language)
    }

    public static func sameAsDefaultTerminal(_ language: AppLanguage = .system) -> String {
        text(en: "Same as Default Terminal", zh: "跟随默认终端", language: language)
    }

    public static func sectionSystemIntegration(_ language: AppLanguage = .system) -> String {
        text(en: "System & Language", zh: "系统与语言", language: language)
    }

    public static func pickerLanguage(_ language: AppLanguage = .system) -> String {
        text(en: "Interface Language", zh: "界面语言", language: language)
    }

    public static func toggleLaunchAtLogin(_ language: AppLanguage = .system) -> String {
        text(
            en: "Launch OpenHere at login",
            zh: "开机自动启动 OpenHere",
            language: language
        )
    }

    public static func toggleShowInMenuBar(_ language: AppLanguage = .system) -> String {
        text(
            en: "Show OpenHere in Menu Bar (works in iCloud & cloud drives)",
            zh: "在菜单栏显示 OpenHere（支持 iCloud 与云盘目录）",
            language: language
        )
    }

    public static func toggleGlobalHotkey(_ language: AppLanguage = .system) -> String {
        text(
            en: "Global Hotkey ⌥⌘T (open active Finder folder in default terminal)",
            zh: "全局快捷键 ⌥⌘T（用默认终端打开当前访达文件夹）",
            language: language
        )
    }

    public static func buttonRescanApps(_ language: AppLanguage = .system) -> String {
        text(en: "Rescan Installed Apps", zh: "重新扫描已安装应用", language: language)
    }

    // MARK: - Apps & Agents Tab

    public static func sectionTerminals(_ count: Int, language: AppLanguage = .system) -> String {
        text(en: "Terminals (\(count) detected)", zh: "终端（已检测到 \(count) 个）", language: language)
    }

    public static func sectionEditors(_ count: Int, language: AppLanguage = .system) -> String {
        text(en: "Editors & IDEs (\(count) detected)", zh: "编辑器与 IDE（已检测到 \(count) 个）", language: language)
    }

    public static func sectionAgents(_ count: Int, language: AppLanguage = .system) -> String {
        text(en: "CLI AI Agents (\(count) detected)", zh: "CLI AI Agent（已检测到 \(count) 个）", language: language)
    }

    public static func placeholderAgentName(_ language: AppLanguage = .system) -> String {
        text(en: "Name (e.g. Grok CLI)", zh: "名称（如 Grok CLI）", language: language)
    }

    public static func placeholderAgentCommand(_ language: AppLanguage = .system) -> String {
        text(en: "CLI or command (e.g. grok, aider --model ...)", zh: "命令（如 grok、aider --model ...）", language: language)
    }

    public static func buttonAddAgent(_ language: AppLanguage = .system) -> String {
        text(en: "Add Agent", zh: "添加 Agent", language: language)
    }

    public static func badgeCustom(_ language: AppLanguage = .system) -> String {
        text(en: "Custom", zh: "自定义", language: language)
    }

    // MARK: - Custom Tab

    public static func groupAddCustomLauncher(_ language: AppLanguage = .system) -> String {
        text(en: "Add Custom Launcher", zh: "添加自定义启动项", language: language)
    }

    public static func placeholderCustomName(_ language: AppLanguage = .system) -> String {
        text(
            en: "Display Name (e.g. Lazygit in Rex, Fork, My Agent)",
            zh: "显示名称（如 Lazygit、Fork、My Agent）",
            language: language
        )
    }

    public static func placeholderCustomAppPath(_ language: AppLanguage = .system) -> String {
        text(
            en: "App Path (optional, e.g. /Applications/Fork.app)",
            zh: "应用路径（可选，如 /Applications/Fork.app）",
            language: language
        )
    }

    public static func buttonBrowse(_ language: AppLanguage = .system) -> String {
        text(en: "Browse…", zh: "浏览…", language: language)
    }

    public static func placeholderCustomAgentCommand(_ language: AppLanguage = .system) -> String {
        text(
            en: "CLI or Command (e.g. grok, my-agent --model fast)",
            zh: "CLI 命令（如 grok、my-agent --model fast）",
            language: language
        )
    }

    public static func placeholderCustomShellCommand(_ language: AppLanguage = .system) -> String {
        text(
            en: "Or Shell Command (variables: {path}, {dir}, {name})",
            zh: "或 Shell 命令（支持变量：{path}、{dir}、{name}）",
            language: language
        )
    }

    public static func hintCustomAgent(_ language: AppLanguage = .system) -> String {
        text(
            en: "Runs interactively inside your selected AI Agent Host Terminal.",
            zh: "将在你设置的 AI Agent 宿主终端中以交互模式运行。",
            language: language
        )
    }

    public static func hintCustomShell(_ language: AppLanguage = .system) -> String {
        text(
            en: "Variables are automatically POSIX-escaped for safety.",
            zh: "路径变量会自动进行 POSIX 安全转义。",
            language: language
        )
    }

    public static func buttonAdd(_ language: AppLanguage = .system) -> String {
        text(en: "Add", zh: "添加", language: language)
    }

    public static func emptyCustomLaunchers(_ language: AppLanguage = .system) -> String {
        text(en: "No custom launchers yet.", zh: "暂无自定义启动项。", language: language)
    }

    // MARK: - Menu & Files Tab

    public static func sectionFinderMenuItems(_ language: AppLanguage = .system) -> String {
        text(en: "Finder & Menu Bar Items", zh: "菜单显示项", language: language)
    }

    public static func toggleCollapseSubmenu(_ language: AppLanguage = .system) -> String {
        text(
            en: "Collapse all items under single 'OpenHere' submenu",
            zh: "将所有右键项折叠到单个「OpenHere」子菜单",
            language: language
        )
    }

    public static func toggleQuickDefaultTerminal(_ language: AppLanguage = .system) -> String {
        text(en: "Show 1-Click Default Terminal item", zh: "显示一键打开默认终端项", language: language)
    }

    public static func toggleTerminalsSubmenu(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Open Terminal' submenu (all installed terminals)", zh: "显示「打开终端」子菜单（全部已安装终端）", language: language)
    }

    public static func toggleEditorsSubmenu(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Open With Editor' submenu", zh: "显示「用编辑器打开」子菜单", language: language)
    }

    public static func toggleAgentsSubmenu(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Open AI Agent' submenu", zh: "显示「打开 AI Agent」子菜单", language: language)
    }

    public static func toggleShowNewFile(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'New File…'", zh: "显示「新建文件…」", language: language)
    }

    public static func toggleShowCopyPath(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Copy Path'", zh: "显示「复制路径」", language: language)
    }

    public static func toggleShowCopyName(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Copy Name'", zh: "显示「复制名称」", language: language)
    }

    public static func toggleShowGoToParent(_ language: AppLanguage = .system) -> String {
        text(en: "Show 'Go to Parent Folder'", zh: "显示「前往上级文件夹」", language: language)
    }

    public static func toggleShowMenuIcons(_ language: AppLanguage = .system) -> String {
        text(en: "Show App & Action Icons", zh: "显示应用与操作图标", language: language)
    }

    public static func sectionNewFileTemplates(_ language: AppLanguage = .system) -> String {
        text(en: "New File Templates", zh: "新建文件模板", language: language)
    }

    public static func placeholderTemplateLabel(_ language: AppLanguage = .system) -> String {
        text(en: "Label (e.g. Swift)", zh: "名称（如 Swift）", language: language)
    }

    public static func placeholderTemplateFilename(_ language: AppLanguage = .system) -> String {
        text(en: "Filename (e.g. main.swift)", zh: "默认文件名（如 main.swift）", language: language)
    }

    // MARK: - New File Sheet

    public static func placeholderNewFilename(_ language: AppLanguage = .system) -> String {
        text(
            en: "File name (e.g. notes.md, main.py, .env)",
            zh: "文件名（如 notes.md、main.py、.env）",
            language: language
        )
    }

    public static func buttonCancel(_ language: AppLanguage = .system) -> String {
        text(en: "Cancel", zh: "取消", language: language)
    }

    public static func buttonCreate(_ language: AppLanguage = .system) -> String {
        text(en: "Create", zh: "创建", language: language)
    }

    public static func errorEmptyFilename(_ language: AppLanguage = .system) -> String {
        text(en: "Please enter a file name.", zh: "请输入文件名。", language: language)
    }

    public static func errorInvalidFilename(_ language: AppLanguage = .system) -> String {
        text(
            en: "File name cannot contain slashes or be '.' / '..'.",
            zh: "文件名不能包含斜杠，也不能为 '.' 或 '..'。",
            language: language
        )
    }

    public static func errorFileExists(_ filename: String, language: AppLanguage = .system) -> String {
        text(
            en: "A file named \"\(filename)\" already exists.",
            zh: "已存在名为「\(filename)」的文件。",
            language: language
        )
    }
}
