import Foundation

public enum L10n {
    public static var isChinese: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
    }

    public static func openIn(_ appName: String) -> String {
        isChinese ? "在 \(appName) 中打开" : "Open in \(appName)"
    }

    public static var openTerminal: String {
        isChinese ? "打开终端" : "Open Terminal"
    }

    public static var openWithEditor: String {
        isChinese ? "用编辑器打开" : "Open With Editor"
    }

    public static var openAIAgent: String {
        isChinese ? "打开 AI Agent" : "Open AI Agent"
    }

    public static var newFile: String {
        isChinese ? "新建文件…" : "New File…"
    }

    public static var copyPath: String {
        isChinese ? "复制路径" : "Copy Path"
    }

    public static var copyName: String {
        isChinese ? "复制名称" : "Copy Name"
    }

    public static var goToParent: String {
        isChinese ? "前往上级文件夹" : "Go to Parent Folder"
    }

    public static var settings: String {
        isChinese ? "OpenHere 设置…" : "OpenHere Settings…"
    }

    public static var toolbarTooltip: String {
        isChinese ? "在终端、编辑器或 AI Agent 中打开当前目录" : "Open current folder in terminal, editor, or AI agent"
    }

    public static var toolbarTooltipDirect: String {
        isChinese ? "点击打开默认终端 · 按住 ⌥ 点击展开完整菜单" : "Click to open default terminal · ⌥+Click for full menu"
    }
}
