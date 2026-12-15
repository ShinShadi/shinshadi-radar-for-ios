import Foundation
import WidgetKit

// MARK: - Pending Navigation Bridge (Control Center / App Intents -> Main App)

public struct RadarPendingRoute: Codable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case category
        case breaking
        case article
        case refresh
    }

    public let kind: Kind
    public let value: String?
    public let createdAt: Date

    public init(kind: Kind, value: String? = nil, createdAt: Date = Date()) {
        self.kind = kind
        self.value = value
        self.createdAt = createdAt
    }
}

// MARK: - Shared App Group Store

public final class RadarStore: @unchecked Sendable {
    public static let shared = RadarStore()

    private let defaults: UserDefaults
    private let cacheFileURL: URL?

    private enum Keys {
        static let bookmarks = "radar_bookmarks_v1"
        static let shareCounts = "radar_share_counts_v1"
        static let userArticles = "radar_user_articles_v1"
        static let lastSyncTimestamp = "radar_last_sync_ts_v1"
        static let pendingRoute = "radar_pending_route_v1"
        static let cachedResponseFallback = "radar_cached_response_fallback_v1"
    }

    private init() {
        if let groupDefaults = UserDefaults(suiteName: RadarConfig.appGroupID) {
            self.defaults = groupDefaults
        } else {
            self.defaults = .standard
        }

        if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: RadarConfig.appGroupID) {
            self.cacheFileURL = container.appendingPathComponent("radar_feed_cache.json")
        } else if let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            self.cacheFileURL = caches.appendingPathComponent("radar_feed_cache.json")
        } else {
            self.cacheFileURL = nil
        }
    }

    // MARK: Feed Cache

    public func saveResponse(_ response: RadarResponse) {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(response) else { return }

        if let url = cacheFileURL {
            try? data.write(to: url, options: .atomic)
        } else {
            defaults.set(data, forKey: Keys.cachedResponseFallback)
        }
        defaults.set(Date().timeIntervalSince1970, forKey: Keys.lastSyncTimestamp)
    }

    public func loadCachedResponse() -> RadarResponse? {
        let decoder = JSONDecoder()
        if let url = cacheFileURL, let data = try? Data(contentsOf: url),
           let decoded = try? decoder.decode(RadarResponse.self, from: data) {
            return decoded
        }
        if let data = defaults.data(forKey: Keys.cachedResponseFallback),
           let decoded = try? decoder.decode(RadarResponse.self, from: data) {
            return decoded
        }
        return nil
    }

    public var lastSyncDate: Date? {
        let ts = defaults.double(forKey: Keys.lastSyncTimestamp)
        return ts > 0 ? Date(timeIntervalSince1970: ts) : nil
    }

    // MARK: Bookmarks

    public func loadBookmarks() -> Set<String> {
        Set(defaults.stringArray(forKey: Keys.bookmarks) ?? [])
    }

    public func saveBookmarks(_ ids: Set<String>) {
        defaults.set(Array(ids), forKey: Keys.bookmarks)
    }

    // MARK: Share Counts

    public func loadShareCounts() -> [String: Int] {
        (defaults.dictionary(forKey: Keys.shareCounts) as? [String: Int]) ?? [:]
    }

    public func saveShareCounts(_ counts: [String: Int]) {
        defaults.set(counts, forKey: Keys.shareCounts)
    }

    // MARK: User-Published Articles

    public func loadUserArticles() -> [RadarArticle] {
        guard let data = defaults.data(forKey: Keys.userArticles),
              let articles = try? JSONDecoder().decode([RadarArticle].self, from: data) else {
            return []
        }
        return articles
    }

    public func saveUserArticles(_ articles: [RadarArticle]) {
        if let data = try? JSONEncoder().encode(articles) {
            defaults.set(data, forKey: Keys.userArticles)
        }
    }

    // MARK: Pending Navigation Route (Control Center -> App)

    public func setPendingRoute(_ route: RadarPendingRoute) {
        if let data = try? JSONEncoder().encode(route) {
            defaults.set(data, forKey: Keys.pendingRoute)
        }
    }

    public func consumePendingRoute() -> RadarPendingRoute? {
        guard let data = defaults.data(forKey: Keys.pendingRoute),
              let route = try? JSONDecoder().decode(RadarPendingRoute.self, from: data) else {
            return nil
        }
        defaults.removeObject(forKey: Keys.pendingRoute)
        // Ignore stale routes older than 30 seconds
        guard Date().timeIntervalSince(route.createdAt) < 30 else { return nil }
        return route
    }

    // MARK: Reload Widgets & Control Center

    public func reloadSystemExtensions() {
        WidgetCenter.shared.reloadAllTimelines()
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadAllControls()
        }
    }
}

// MARK: - Live API Client

public actor RadarAPIClient {
    public static let shared = RadarAPIClient()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 18
        config.timeoutIntervalForResource = 25
        config.waitsForConnectivity = false
        self.session = URLSession(configuration: config)
    }

    public func fetchLiveFeed(forceFresh: Bool = false) async throws -> RadarResponse {
        var components = URLComponents(url: RadarConfig.apiNewsURL, resolvingAgainstBaseURL: false)!
        if forceFresh {
            components.queryItems = [URLQueryItem(name: "fresh", value: "1")]
        }

        var request = URLRequest(url: components.url ?? RadarConfig.apiNewsURL)
        request.cachePolicy = forceFresh ? .reloadIgnoringLocalCacheData : .useProtocolCachePolicy
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ShinShadiRadar-iOS/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(RadarResponse.self, from: data)
        if !decoded.articles.isEmpty {
            RadarStore.shared.saveResponse(decoded)
        }
        return decoded
    }

    /// Fetches fresh feed or gracefully falls back to App Group cache / bundled seeds.
    public func fetchOrCached(forceFresh: Bool = false) async -> RadarResponse {
        do {
            let live = try await fetchLiveFeed(forceFresh: forceFresh)
            if !live.articles.isEmpty {
                return live
            }
        } catch {
            // Fall back to shared App Group cache below
        }

        if let cached = RadarStore.shared.loadCachedResponse(), !cached.articles.isEmpty {
            return cached
        }

        return RadarResponse(
            updatedAt: ISO8601DateFormatter.radarStandard.string(from: Date()),
            sourcesOk: 0,
            sourcesTotal: 39,
            articles: RadarArticle.fallbackSamples
        )
    }
}
