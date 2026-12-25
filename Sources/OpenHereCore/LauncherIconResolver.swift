import AppKit
import Foundation
import ObjectiveC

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

    /// Sets `item.image` and ensures non-symbol icons remain visible on macOS 27+,
    /// where AppKit defaults `NSMenuItem.preferredImageVisibility` to `.automatic`
    /// and hides non-symbol menu images unless `.visible` is explicitly requested.
    /// Uses an Objective-C runtime selector check so this compiles on older macOS SDKs as well.
    public static func applyMenuImage(_ image: NSImage?, to item: NSMenuItem) {
        item.image = image
        guard image != nil else { return }
        let selector = Selector(("setPreferredImageVisibility:"))
        guard item.responds(to: selector),
              let method = class_getInstanceMethod(type(of: item), selector) else {
            return
        }
        typealias SetterIMP = @convention(c) (AnyObject, Selector, Int) -> Void
        let imp = unsafeBitCast(method_getImplementation(method), to: SetterIMP.self)
        imp(item, selector, 1) // NSMenuItemImageVisibilityVisible
    }

    public static func officialAgentIcon(
        for launcher: Launcher,
        in bundle: Bundle,
        size: CGFloat = 16
    ) -> NSImage? {
        for key in iconLookupKeys(for: launcher) {
            // Color official brand icon (e.g. claude, gemini, qwen, amp, aider, droid)
            if let img = loadBundledPNG(named: "agent-\(key)", in: bundle, size: size) {
                img.isTemplate = false
                return img
            }
            // Monochrome official brand icon (e.g. codex, grok, cursor-agent, copilot, opencode, goose, kimi)
            // Rendered as a template image so macOS adapts it automatically for Light Mode, Dark Mode, and menu hover.
            if let img = loadBundledPNG(named: "agent-\(key)Template", in: bundle, size: size) {
                img.isTemplate = true
                return img
            }
        }
        return nil
    }

    /// Resolves the on-disk PNG path for an official bundled AI agent brand icon
    /// inside a given `Resources` directory (preferring `@2x` Retina assets).
    public static func bundledAgentIconFile(
        for launcher: Launcher,
        inResourcesDirectory resourcesDir: URL
    ) -> (path: String, isTemplate: Bool)? {
        let fm = FileManager.default
        for key in iconLookupKeys(for: launcher) {
            for suffix in ["@2x.png", ".png"] {
                let colorURL = resourcesDir.appendingPathComponent("agent-\(key)\(suffix)")
                if fm.fileExists(atPath: colorURL.path) {
                    return (colorURL.path, false)
                }
            }
            for suffix in ["Template@2x.png", "Template.png"] {
                let templateURL = resourcesDir.appendingPathComponent("agent-\(key)\(suffix)")
                if fm.fileExists(atPath: templateURL.path) {
                    return (templateURL.path, true)
                }
            }
        }
        return nil
    }

    /// Loads a bundled loose `@1x` / `@2x` PNG pair directly via `Bundle.url(forResource:withExtension:)`
    /// (avoiding noisy CoreUI `Assets.car` lookup faults when no asset catalog is present),
    /// falling back to `Bundle.image(forResource:)` if needed.
    private static func loadBundledPNG(named name: String, in bundle: Bundle, size: CGFloat) -> NSImage? {
        let targetSize = NSSize(width: size, height: size)
        let urls = [
            bundle.url(forResource: name, withExtension: "png"),
            bundle.url(forResource: "\(name)@2x", withExtension: "png")
        ].compactMap { $0 }

        if !urls.isEmpty {
            let image = NSImage(size: targetSize)
            for url in urls {
                if let data = try? Data(contentsOf: url),
                   let rep = NSBitmapImageRep(data: data) {
                    rep.size = targetSize
                    image.addRepresentation(rep)
                }
            }
            if !image.representations.isEmpty {
                return image
            }
        }

        if let img = bundle.image(forResource: name) {
            let copy = (img.copy() as? NSImage) ?? img
            copy.size = targetSize
            return copy
        }
        return nil
    }
}
