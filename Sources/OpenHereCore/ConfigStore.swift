import Foundation

/// Persists OpenHere configuration into UserDefaults domain `dev.openhere.app`
/// so the sandboxed FinderSync extension can read it on macOS 13–27 without
/// requiring a Team-ID-prefixed App Group (which fails for ad-hoc signed builds).
public final class ConfigStore {
    public static let shared = ConfigStore()

    private let suiteName: String
    private let fileURL: URL?

    public init(
        suiteName: String = OpenHereConstants.appBundleID,
        mirrorToConfigFile: Bool = true
    ) {
        self.suiteName = suiteName
        if mirrorToConfigFile {
            let dir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/openhere", isDirectory: true)
            self.fileURL = dir.appendingPathComponent("config.json")
        } else {
            self.fileURL = nil
        }
    }

    private var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    public func loadConfig() -> OpenHereConfig {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: OpenHereConstants.configDefaultsKey),
           let cfg = try? decoder.decode(OpenHereConfig.self, from: data) {
            return cfg
        }
        if let fileURL,
           let data = try? Data(contentsOf: fileURL),
           let cfg = try? decoder.decode(OpenHereConfig.self, from: data) {
            return cfg
        }
        return OpenHereConfig()
    }

    public func saveConfig(_ config: OpenHereConfig) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }

        defaults.set(data, forKey: OpenHereConstants.configDefaultsKey)
        defaults.synchronize()

        if let fileURL {
            let dir = fileURL.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    /// Saves the host app's detected launcher snapshot so the sandboxed Finder extension
    /// doesn't have to probe CLI paths or shell PATH on every right-click.
    public func saveDetectedLaunchers(_ launchers: [DetectedLauncher]) {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(launchers) else { return }
        defaults.set(data, forKey: OpenHereConstants.cachedAppsDefaultsKey)
        defaults.synchronize()
    }

    public func loadDetectedLaunchers() -> [DetectedLauncher]? {
        guard let data = defaults.data(forKey: OpenHereConstants.cachedAppsDefaultsKey) else {
            return nil
        }
        return try? JSONDecoder().decode([DetectedLauncher].self, from: data)
    }

    /// Refreshes detected launchers on the non-sandboxed host/CLI side and updates defaults cache.
    @discardableResult
    public func refreshDetectedLaunchers(config: OpenHereConfig? = nil) -> [DetectedLauncher] {
        let cfg = config ?? loadConfig()
        let detected = BuiltinRegistry.detectInstalled(config: cfg)
        saveDetectedLaunchers(detected)
        return detected
    }
}
