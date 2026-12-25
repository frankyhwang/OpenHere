import Foundation

/// Persists OpenHere configuration into UserDefaults domain `dev.openhere.app`
/// so the sandboxed FinderSync extension can read it on macOS 13–27 without
/// requiring a Team-ID-prefixed App Group (which fails for ad-hoc signed builds).
///
/// On the non-sandboxed host/CLI side, configuration is also mirrored to
/// `~/.config/openhere/config.json`. If the user edits that JSON file externally,
/// `loadConfig()` automatically picks up the newer file and syncs it back into
/// UserDefaults so FinderSync sees the changes immediately.
public final class ConfigStore {
    public static let shared = ConfigStore()

    private let suiteName: String
    public let configFileURL: URL?

    public init(
        suiteName: String = OpenHereConstants.appBundleID,
        mirrorToConfigFile: Bool = true,
        configFileURL: URL? = nil
    ) {
        self.suiteName = suiteName
        if let configFileURL {
            self.configFileURL = configFileURL
        } else if mirrorToConfigFile {
            let dir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/openhere", isDirectory: true)
            self.configFileURL = dir.appendingPathComponent("config.json")
        } else {
            self.configFileURL = nil
        }
    }

    private var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    public func loadConfig() -> OpenHereConfig {
        let decoder = JSONDecoder()

        if let synced = syncFromConfigFileIfNewer(decoder: decoder) {
            return synced
        }

        if let data = defaults.data(forKey: OpenHereConstants.configDefaultsKey),
           let cfg = try? decoder.decode(OpenHereConfig.self, from: data) {
            return cfg
        }
        if let configFileURL,
           let data = try? Data(contentsOf: configFileURL),
           let cfg = try? decoder.decode(OpenHereConfig.self, from: data) {
            writeToDefaultsOnly(data: data, fileMTime: fileModificationTime(of: configFileURL))
            return cfg
        }
        return OpenHereConfig()
    }

    /// Checks whether `~/.config/openhere/config.json` was modified externally since our last write.
    /// If newer and valid JSON, updates UserDefaults and returns the decoded configuration.
    @discardableResult
    public func syncFromConfigFileIfNewer(decoder: JSONDecoder = JSONDecoder()) -> OpenHereConfig? {
        guard let configFileURL,
              let fileMTime = fileModificationTime(of: configFileURL) else {
            return nil
        }
        let recordedMTime = defaults.double(forKey: OpenHereConstants.configFileMTimeKey)
        guard recordedMTime == 0 || fileMTime > recordedMTime + 0.5 else {
            return nil
        }
        guard let data = try? Data(contentsOf: configFileURL),
              let cfg = try? decoder.decode(OpenHereConfig.self, from: data) else {
            return nil
        }
        writeToDefaultsOnly(data: data, fileMTime: fileMTime)
        return cfg
    }

    public func saveConfig(_ config: OpenHereConfig) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }

        var writtenMTime: TimeInterval?
        if let configFileURL {
            let dir = configFileURL.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? data.write(to: configFileURL, options: .atomic)
            writtenMTime = fileModificationTime(of: configFileURL)
        }

        writeToDefaultsOnly(data: data, fileMTime: writtenMTime)
    }

    private func writeToDefaultsOnly(data: Data, fileMTime: TimeInterval?) {
        defaults.set(data, forKey: OpenHereConstants.configDefaultsKey)
        if let fileMTime {
            defaults.set(fileMTime, forKey: OpenHereConstants.configFileMTimeKey)
        }
        defaults.synchronize()
    }

    private func fileModificationTime(of url: URL) -> TimeInterval? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let date = attrs[.modificationDate] as? Date else {
            return nil
        }
        return date.timeIntervalSince1970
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
