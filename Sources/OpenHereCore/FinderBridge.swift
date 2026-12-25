import Foundation

public enum FinderBridge {
    /// Returns the POSIX path of the active Finder window's current folder,
    /// including iCloud Drive / cloud File Provider folders and Desktop.
    public static func activeFinderDirectory() -> String? {
        let script = """
        tell application "Finder"
            if (count of Finder windows) > 0 then
                set targetFolder to target of front Finder window
                return POSIX path of (targetFolder as alias)
            else
                return POSIX path of (insertion location as alias)
            end if
        end tell
        """
        return runAppleScriptReturningString(script)
    }

    /// Returns the first selected item's POSIX path in Finder, or falls back to the active directory.
    public static func activeFinderTargetPath() -> String? {
        let script = """
        tell application "Finder"
            set sel to selection
            if (count of sel) > 0 then
                return POSIX path of (item 1 of sel as alias)
            else if (count of Finder windows) > 0 then
                return POSIX path of ((target of front Finder window) as alias)
            else
                return POSIX path of (insertion location as alias)
            end if
        end tell
        """
        return runAppleScriptReturningString(script)
    }

    private static func runAppleScriptReturningString(_ source: String) -> String? {
        var error: NSDictionary?
        guard let appleScript = NSAppleScript(source: source) else { return nil }
        let descriptor = appleScript.executeAndReturnError(&error)
        guard error == nil, let raw = descriptor.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if raw.count > 1 && raw.hasSuffix("/") {
            return String(raw.dropLast())
        }
        return raw
    }
}
