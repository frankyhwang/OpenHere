import Foundation

public struct EnvironmentResolver: Sendable {
    public static let shared = EnvironmentResolver()

    public init() {}

    /// Standard + user-local directories where developer CLIs live on macOS,
    /// including paths absent from LaunchServices' minimal default PATH.
    public func candidateBinaryDirectories(homeDirectory: String = NSHomeDirectory()) -> [String] {
        var dirs: [String] = [
            "\(homeDirectory)/.local/bin",
            "\(homeDirectory)/.grok/bin",
            "\(homeDirectory)/.opencode/bin",
            "\(homeDirectory)/.amp/bin",
            "\(homeDirectory)/.claude/local",
            "\(homeDirectory)/.codex/bin",
            "/opt/homebrew/bin",
            "/opt/homebrew/sbin",
            "/usr/local/bin",
            "/usr/local/sbin",
            "\(homeDirectory)/.cargo/bin",
            "\(homeDirectory)/bin",
            "\(homeDirectory)/go/bin",
            "\(homeDirectory)/.volta/bin",
            "\(homeDirectory)/.mise/shims",
            "\(homeDirectory)/.asdf/shims",
            "\(homeDirectory)/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS",
            "/Applications/Rex.app/Contents/MacOS",
            "/Applications/Visual Studio Code.app/Contents/Resources/app/bin",
            "/Applications/Cursor.app/Contents/Resources/app/bin",
            "/Applications/Windsurf.app/Contents/Resources/app/bin",
            "/Applications/Zed.app/Contents/MacOS",
            "/Applications/WezTerm.app/Contents/MacOS",
            "/Applications/Ghostty.app/Contents/MacOS",
            "/Applications/kitty.app/Contents/MacOS",
            "/usr/bin",
            "/bin"
        ]

        // Include newest installed nvm node bin directory if present
        let nvmVersions = "\(homeDirectory)/.nvm/versions/node"
        if let versions = try? FileManager.default.contentsOfDirectory(atPath: nvmVersions) {
            let sorted = versions.sorted { $0.compare($1, options: .numeric) == .orderedDescending }
            for v in sorted {
                dirs.append("\(nvmVersions)/\(v)/bin")
            }
        }

        // Also include anything in current process PATH
        if let envPath = ProcessInfo.processInfo.environment["PATH"] {
            for part in envPath.split(separator: ":").map(String.init) where !part.isEmpty {
                dirs.append(part)
            }
        }

        // Deduplicate while preserving priority order
        var seen = Set<String>()
        return dirs.filter { seen.insert($0).inserted }
    }

    public func resolvedPATH(homeDirectory: String = NSHomeDirectory()) -> String {
        candidateBinaryDirectories(homeDirectory: homeDirectory).joined(separator: ":")
    }

    public func findExecutable(named binary: String, homeDirectory: String = NSHomeDirectory()) -> String? {
        let fm = FileManager.default
        if binary.hasPrefix("/") {
            return fm.isExecutableFile(atPath: binary) ? binary : nil
        }

        for dir in candidateBinaryDirectories(homeDirectory: homeDirectory) {
            let candidate = (dir as NSString).appendingPathComponent(binary)
            if fm.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }
}
