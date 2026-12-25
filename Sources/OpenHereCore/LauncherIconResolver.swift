import AppKit
import Foundation

public enum LauncherIconResolver {
    /// Returns candidate resource keys (without the `agent-` prefix) to match official
    /// bundled brand icons for an AI agent or CLI launcher.
    public static func iconLookupKeys(for launcher: Launcher) -> [String] {
        var keys: [String] = []
        let normalizedID = launcher.id.lowercased()
        if !normalizedID.isEmpty {
            keys.append(normalizedID)
        }
        if let cli = launcher.cliBinary?.trimmingCharacters(in: .whitespacesAndNewlines), !cli.isEmpty {
            let bin = URL(fileURLWithPath: cli).lastPathComponent.lowercased()
            if !bin.isEmpty && !keys.contains(bin) {
                keys.append(bin)
            }
        }
        return keys
    }

    /// Resolves the best native icon for any detected launcher:
    /// 1. Official `.app` bundle icon via `NSWorkspace` (terminals, editors, custom apps)
    /// 2. Official bundled brand icon for CLI AI agents (color PNG or adaptive Light/Dark Template PNG)
    /// 3. SF Symbol fallback
    public static func icon(
        for detected: DetectedLauncher,
        in bundle: Bundle,
        size: CGFloat = 16
    ) -> NSImage? {
        if let appPath = detected.resolvedAppPath {
            let img = NSWorkspace.shared.icon(forFile: appPath)
            img.size = NSSize(width: size, height: size)
            return img
        }

        if let brand = officialAgentIcon(for: detected.launcher, in: bundle, size: size) {
            return brand
        }

        if let sym = detected.launcher.iconSymbol,
           let img = NSImage(systemSymbolName: sym, accessibilityDescription: detected.launcher.name) {
            img.isTemplate = true
            return img
        }

        return nil
    }

    public static func officialAgentIcon(
        for launcher: Launcher,
        in bundle: Bundle,
        size: CGFloat = 16
    ) -> NSImage? {
        for key in iconLookupKeys(for: launcher) {
            // Color official brand icon (e.g. claude, gemini, qwen, amp, aider, droid)
            if let img = bundle.image(forResource: "agent-\(key)") {
                let copy = (img.copy() as? NSImage) ?? img
                copy.isTemplate = false
                copy.size = NSSize(width: size, height: size)
                return copy
            }
            // Monochrome official brand icon (e.g. codex, grok, cursor-agent, copilot, opencode, goose, kimi)
            // Rendered as a template image so macOS adapts it automatically for Light Mode, Dark Mode, and menu hover.
            if let img = bundle.image(forResource: "agent-\(key)Template") {
                let copy = (img.copy() as? NSImage) ?? img
                copy.isTemplate = true
                copy.size = NSSize(width: size, height: size)
                return copy
            }
        }
        return nil
    }
}
