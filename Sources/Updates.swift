import Foundation

/// Asks GitHub once a day whether there is a newer version.
enum Updates {
    static let isEnabledKey = "checksForUpdates"
    static let latestVersionKey = "latestVersion"
    private static let nextCheckKey = "nextUpdateCheck"
    static let keys = [isEnabledKey, latestVersionKey, nextCheckKey]
    static let defaults: [String: Any] = [isEnabledKey: true]

    static let pageURL = URL(string: "https://github.com/MikhailovAl/sad-finder/releases/latest")!
    private static let apiURL = URL(string: "https://api.github.com/repos/MikhailovAl/sad-finder/releases/latest")!

    private struct Release: Decodable {
        let tag_name: String
    }

    /// The newer version, or nil if this one is the latest.
    static var available: String? {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: isEnabledKey), let latest = defaults.string(forKey: latestVersionKey),
            let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            isNewer(latest, than: current)
        else { return nil }
        return latest
    }

    static func title(for version: String) -> String {
        localized("Update to \(version)…", "Обновить до \(version)…")
    }

    /// Cheap to call often: it does nothing until the next check is due.
    static func checkIfDue(now: Date = Date()) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: isEnabledKey) else { return }
        if let next = defaults.object(forKey: nextCheckKey) as? Date, now < next { return }

        // Try again in an hour if this check fails, for example without a connection.
        defaults.set(now.addingTimeInterval(60 * 60), forKey: nextCheckKey)
        Task { @MainActor in
            guard let version = await latestVersion() else { return }
            defaults.set(version, forKey: latestVersionKey)
            defaults.set(now.addingTimeInterval(24 * 60 * 60), forKey: nextCheckKey)
        }
    }

    static func latestVersion() async -> String? {
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(from: apiURL),
            (response as? HTTPURLResponse)?.statusCode == 200,
            let release = try? JSONDecoder().decode(Release.self, from: data)
        else { return nil }
        return release.tag_name.hasPrefix("v") ? String(release.tag_name.dropFirst()) : release.tag_name
    }

    static func isNewer(_ version: String, than current: String) -> Bool {
        current.compare(version, options: .numeric) == .orderedAscending
    }
}
