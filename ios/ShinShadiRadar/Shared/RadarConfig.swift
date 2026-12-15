import Foundation

public enum RadarConfig {
    public static let siteBaseURL = URL(string: "https://shinshadi-radar.vercel.app")!
    public static let apiNewsURL = URL(string: "https://shinshadi-radar.vercel.app/api/news")!
    public static let appGroupID = "group.com.shinshadi.radar"
    public static let urlScheme = "shinshadiradar"
    public static let autoRefreshInterval: TimeInterval = 300 // 5 minutes
    public static let widgetRefreshMinutes: Int = 15

    public static func resolveImageURL(_ raw: String?) -> URL? {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        if raw.hasPrefix("http://") || raw.hasPrefix("https://") {
            return URL(string: raw)
        }
        let cleaned = raw.hasPrefix("./") ? String(raw.dropFirst(2)) : raw.hasPrefix("/") ? String(raw.dropFirst(1)) : raw
        return siteBaseURL.appendingPathComponent(cleaned)
    }

    public static func articleDeepLink(id: String) -> URL {
        var components = URLComponents()
        components.scheme = urlScheme
        components.host = "article"
        components.path = "/\(id)"
        return components.url ?? URL(string: "\(urlScheme)://home")!
    }

    public static func categoryDeepLink(_ category: RadarCategory) -> URL {
        URL(string: "\(urlScheme)://category/\(category.rawValue)")!
    }

    public static var breakingDeepLink: URL {
        URL(string: "\(urlScheme)://breaking")!
    }

    public static var refreshDeepLink: URL {
        URL(string: "\(urlScheme)://refresh")!
    }
}
