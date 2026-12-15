import Foundation
import SwiftUI
import AppIntents

// MARK: - Radar Category (AppEnum for Widgets & Control Center)

public enum RadarCategory: String, Codable, CaseIterable, Identifiable, Sendable, AppEnum {
    case all
    case gaming
    case reviews
    case entertainment
    case pc
    case cars

    public var id: String { rawValue }

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "قسم الرادار")
    }

    public static var caseDisplayRepresentations: [RadarCategory: DisplayRepresentation] {
        [
            .all: DisplayRepresentation(title: "الكل", subtitle: "جميع إشارات الرادار"),
            .gaming: DisplayRepresentation(title: "ألعاب فيديو", subtitle: "IGN • GameSpot • TrueGaming"),
            .reviews: DisplayRepresentation(title: "تقييم ألعاب", subtitle: "Metacritic • OpenCritic • RT • IMDb"),
            .entertainment: DisplayRepresentation(title: "ترفيه", subtitle: "سينما • أنمي • مانجا • مانهوا"),
            .pc: DisplayRepresentation(title: "PC", subtitle: "هاردوير وكروت شاشة"),
            .cars: DisplayRepresentation(title: "سيارات", subtitle: "أخبار ومراجعات السيارات"),
        ]
    }

    public var arabicLabel: String {
        switch self {
        case .all: return "الكل"
        case .gaming: return "ألعاب فيديو"
        case .reviews: return "تقييم ألعاب"
        case .entertainment: return "ترفيه"
        case .pc: return "PC"
        case .cars: return "سيارات"
        }
    }

    public var tacticalCode: String {
        switch self {
        case .all: return "ALL"
        case .gaming: return "GAMING"
        case .reviews: return "SCORES"
        case .entertainment: return "ENT"
        case .pc: return "PC_SYS"
        case .cars: return "AUTO"
        }
    }

    public var hashtag: String {
        switch self {
        case .all: return "#ShinShadi_Radar"
        case .gaming: return "#ألعاب_فيديو"
        case .reviews: return "#تقييمات"
        case .entertainment: return "#ترفيه #أنمي #سينما"
        case .pc: return "#PC"
        case .cars: return "#سيارات"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .all: return "dot.radiowaves.left.and.right"
        case .gaming: return "gamecontroller.fill"
        case .reviews: return "star.circle.fill"
        case .entertainment: return "film.stack.fill"
        case .pc: return "cpu.fill"
        case .cars: return "car.fill"
        }
    }

    public var accentColor: Color {
        switch self {
        case .all: return RadarTheme.volt
        case .gaming: return RadarTheme.volt
        case .reviews: return Color(hex: "#FBBF24")
        case .entertainment: return RadarTheme.synth
        case .pc: return RadarTheme.signal
        case .cars: return RadarTheme.crimson
        }
    }

    public var foregroundOnBadge: Color {
        switch self {
        case .all, .gaming, .reviews, .pc: return RadarTheme.obsidian
        case .entertainment, .cars: return .white
        }
    }

    public var fallbackImagePath: String {
        switch self {
        case .all, .gaming: return "./images/gaming.jpg"
        case .reviews: return "./images/reviews.jpg"
        case .entertainment: return "./images/anime.jpg"
        case .pc: return "./images/pc.jpg"
        case .cars: return "./images/cars.jpg"
        }
    }

    public var subFilters: [RadarSubFilter] {
        switch self {
        case .reviews:
            return [
                .init(id: "all", label: "كل التقييمات"),
                .init(id: "game-review", label: "تقييم الألعاب"),
                .init(id: "cinema-review", label: "تقييم السينما والأفلام"),
                .init(id: "platform:metacritic", label: "Metacritic"),
                .init(id: "platform:opencritic", label: "OpenCritic"),
                .init(id: "platform:rottentomatoes", label: "Rotten Tomatoes"),
                .init(id: "platform:imdb", label: "IMDb"),
            ]
        case .entertainment:
            return [
                .init(id: "all", label: "كل الترفيه"),
                .init(id: "cinema", label: "سينما وأفلام"),
                .init(id: "anime", label: "أنمي"),
                .init(id: "manga", label: "مانجا"),
                .init(id: "manhwa", label: "مانهوا كورية"),
            ]
        case .cars:
            return [
                .init(id: "all", label: "كل السيارات"),
                .init(id: "car-news", label: "أخبار السيارات"),
                .init(id: "car-review", label: "مراجعات وتجارب قيادة"),
            ]
        default:
            return []
        }
    }
}

public struct RadarSubFilter: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String

    public init(id: String, label: String) {
        self.id = id
        self.label = label
    }
}

public enum RadarSortOption: String, CaseIterable, Identifiable, Sendable {
    case newest
    case score
    case shared

    public var id: String { rawValue }

    public var arabicLabel: String {
        switch self {
        case .newest: return "الأحدث أولاً"
        case .score: return "الأعلى تقييماً"
        case .shared: return "الأكثر مشاركة"
        }
    }
}

public enum RatingPlatformStyle: String, Sendable {
    case metacritic
    case opencritic
    case rottentomatoes
    case imdb
    case ign
    case gamespot

    public var label: String {
        switch self {
        case .metacritic: return "METACRITIC"
        case .opencritic: return "OPENCRITIC"
        case .rottentomatoes: return "ROTTEN TOMATOES"
        case .imdb: return "IMDb"
        case .ign: return "IGN REVIEW"
        case .gamespot: return "GAMESPOT"
        }
    }

    public var backgroundColor: Color {
        switch self {
        case .metacritic: return RadarTheme.volt
        case .opencritic: return RadarTheme.signal
        case .rottentomatoes: return RadarTheme.crimson
        case .imdb: return RadarTheme.imdbYellow
        case .ign: return RadarTheme.crimson
        case .gamespot: return Color(hex: "#FBBF24")
        }
    }

    public var foregroundColor: Color {
        switch self {
        case .metacritic, .opencritic, .imdb, .gamespot: return RadarTheme.obsidian
        case .rottentomatoes, .ign: return .white
        }
    }
}

// MARK: - API Models

public struct RadarResponse: Codable, Sendable {
    public let updatedAt: String
    public let refreshIntervalMs: Int?
    public let sourcesOk: Int?
    public let sourcesTotal: Int?
    public let translationMode: String?
    public let translatedCount: Int?
    public let cachedTranslations: Int?
    public let articles: [RadarArticle]

    public init(
        updatedAt: String,
        refreshIntervalMs: Int? = 300_000,
        sourcesOk: Int? = nil,
        sourcesTotal: Int? = nil,
        translationMode: String? = nil,
        translatedCount: Int? = nil,
        cachedTranslations: Int? = nil,
        articles: [RadarArticle]
    ) {
        self.updatedAt = updatedAt
        self.refreshIntervalMs = refreshIntervalMs
        self.sourcesOk = sourcesOk
        self.sourcesTotal = sourcesTotal
        self.translationMode = translationMode
        self.translatedCount = translatedCount
        self.cachedTranslations = cachedTranslations
        self.articles = articles
    }

    public var updatedDate: Date {
        ISO8601DateFormatter.radarFractional.date(from: updatedAt)
            ?? ISO8601DateFormatter.radarStandard.date(from: updatedAt)
            ?? Date()
    }
}

public struct RadarArticle: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let category: String
    public let subCategory: String?
    public let ratingPlatform: String?
    public let score: Double?
    public let scoreScale: String?
    public let verdict: String?
    public let reviewCount: Int?
    public let mediaType: String?
    public let isBreaking: Bool?
    public let isFeatured: Bool?
    public let date: String?
    public let publishedAt: String?
    public let dateLabel: String?
    public let readTime: String?
    public let title: String
    public let cleanTitle: String?
    public let excerpt: String
    public let keyPoints: [String]?
    public let body: [String]?
    public let tags: [String]?
    public let image: String?
    public let fallbackImage: String?
    public let source: String?
    public let sourceUrl: String?
    public let shares: Int?
    public let isLive: Bool?

    public init(
        id: String,
        category: String,
        subCategory: String? = nil,
        ratingPlatform: String? = nil,
        score: Double? = nil,
        scoreScale: String? = nil,
        verdict: String? = nil,
        reviewCount: Int? = nil,
        mediaType: String? = nil,
        isBreaking: Bool? = false,
        isFeatured: Bool? = false,
        date: String? = nil,
        publishedAt: String? = nil,
        dateLabel: String? = nil,
        readTime: String? = nil,
        title: String,
        cleanTitle: String? = nil,
        excerpt: String,
        keyPoints: [String]? = nil,
        body: [String]? = nil,
        tags: [String]? = nil,
        image: String? = nil,
        fallbackImage: String? = nil,
        source: String? = nil,
        sourceUrl: String? = nil,
        shares: Int? = 0,
        isLive: Bool? = true
    ) {
        self.id = id
        self.category = category
        self.subCategory = subCategory
        self.ratingPlatform = ratingPlatform
        self.score = score
        self.scoreScale = scoreScale
        self.verdict = verdict
        self.reviewCount = reviewCount
        self.mediaType = mediaType
        self.isBreaking = isBreaking
        self.isFeatured = isFeatured
        self.date = date
        self.publishedAt = publishedAt
        self.dateLabel = dateLabel
        self.readTime = readTime
        self.title = title
        self.cleanTitle = cleanTitle
        self.excerpt = excerpt
        self.keyPoints = keyPoints
        self.body = body
        self.tags = tags
        self.image = image
        self.fallbackImage = fallbackImage
        self.source = source
        self.sourceUrl = sourceUrl
        self.shares = shares
        self.isLive = isLive
    }

    public var radarCategory: RadarCategory {
        RadarCategory(rawValue: category) ?? .gaming
    }

    public var platformStyle: RatingPlatformStyle? {
        guard let ratingPlatform else { return nil }
        return RatingPlatformStyle(rawValue: ratingPlatform.lowercased())
    }

    public var resolvedImageURL: URL? {
        RadarConfig.resolveImageURL(image)
            ?? RadarConfig.resolveImageURL(fallbackImage)
            ?? RadarConfig.resolveImageURL(radarCategory.fallbackImagePath)
    }

    public var resolvedSourceURL: URL? {
        guard let sourceUrl, let url = URL(string: sourceUrl) else { return nil }
        return url
    }

    public var webShareURL: String {
        if let sourceUrl, !sourceUrl.isEmpty {
            return sourceUrl
        }
        let encoded = id.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? id
        return "\(RadarConfig.siteBaseURL.absoluteString)/#article=\(encoded)"
    }

    public var deepLinkURL: URL {
        RadarConfig.articleDeepLink(id: id)
    }

    public var formattedScore: String? {
        guard let score else { return nil }
        let formattedNumber = score.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(score))
            : String(format: "%.1f", score)
        switch scoreScale {
        case "%": return "\(formattedNumber)%"
        case "10": return "\(formattedNumber)/10"
        default: return "\(formattedNumber)/100"
        }
    }

    public var scorePercent: Int {
        guard let score else { return 0 }
        if scoreScale == "10" {
            return min(100, Int((score * 10).rounded()))
        }
        return min(100, Int(score.rounded()))
    }

    public var publishedDate: Date {
        if let publishedAt {
            if let d = ISO8601DateFormatter.radarFractional.date(from: publishedAt) { return d }
            if let d = ISO8601DateFormatter.radarStandard.date(from: publishedAt) { return d }
        }
        return Date.distantPast
    }

    public func buildShareText(platform: SharePlatform) -> String {
        let cat = radarCategory
        let scoreHeader: String
        if let formattedScore {
            let verdictSuffix = verdict.map { " (\($0))" } ?? ""
            scoreHeader = "⭐ تقييم \(source ?? ""): \(formattedScore)\(verdictSuffix)\n"
        } else {
            scoreHeader = ""
        }

        switch platform {
        case .x:
            return "📡 \(title)\n\(scoreHeader)\n\(excerpt)\n\n\(cat.hashtag) #ShinShadi_Radar\n\(webShareURL)"
        case .whatsapp:
            return "*📡 ShinShadi Radar | \(cat.arabicLabel)*\n\(scoreHeader)*\(title)*\n\n\(excerpt)\n\n🔗 التفاصيل: \(webShareURL)"
        }
    }
}

public enum SharePlatform: String, CaseIterable, Sendable {
    case x
    case whatsapp
}

// MARK: - Sample / Fallback Articles

public extension RadarArticle {
    static let fallbackSamples: [RadarArticle] = [
        RadarArticle(
            id: "seed-gaming-1",
            category: "gaming",
            subCategory: "news",
            isBreaking: true,
            isFeatured: true,
            date: "2026-12-15",
            publishedAt: ISO8601DateFormatter.radarStandard.string(from: Date()),
            dateLabel: "تغطية مباشرة",
            readTime: "دقيقتان",
            title: "ShinShadi Radar متصل — أحدث أخبار IGN و GameSpot و Eurogamer و TrueGaming",
            excerpt: "رادارك التكتيكي المباشر لأحدث أخبار ألعاب الفيديو والتقييمات والترفيه والـ PC والسيارات بتحديث حي كل 5 دقائق.",
            keyPoints: [
                "تغطية فورية من أكثر من 35 مصدراً عالمياً وعربياً.",
                "دعم الويدجت التفاعلي واختصارات مركز التحكم في آيفون."
            ],
            body: [
                "اسحب للأسفل أو اضغط زر التحديث لجلب أحدث الإشارات من خادم ShinShadi Radar."
            ],
            tags: ["IGN", "GameSpot", "ShinShadi_Radar"],
            image: "./images/gaming.jpg",
            source: "ShinShadi Radar",
            sourceUrl: "https://shinshadi-radar.vercel.app/"
        ),
        RadarArticle(
            id: "seed-reviews-1",
            category: "reviews",
            subCategory: "game-review",
            ratingPlatform: "metacritic",
            score: 94,
            scoreScale: "100",
            verdict: "إشادة عالمية",
            mediaType: "game",
            isBreaking: true,
            date: "2026-12-15",
            publishedAt: ISO8601DateFormatter.radarStandard.string(from: Date().addingTimeInterval(-300)),
            dateLabel: "Metacritic Live",
            readTime: "ملخص تقييم",
            title: "رادار التقييمات الحية: Metacritic • OpenCritic • Rotten Tomatoes • IMDb",
            excerpt: "تقييمات الألعاب والأفلام والسينما تتحدث تلقائياً كل 5 دقائق مع درجات النقاد والجمهور.",
            keyPoints: [
                "تقييمات الألعاب من Metacritic و OpenCritic.",
                "تقييمات السينما والأفلام من Rotten Tomatoes و IMDb."
            ],
            body: [
                "افتح قسم تقييم ألعاب لاستعراض أحدث درجات النقاد للألعاب والأفلام ومشاركتها فوراً عبر X وواتساب."
            ],
            tags: ["Metacritic", "OpenCritic", "RottenTomatoes", "IMDb"],
            image: "./images/reviews.jpg",
            source: "Metacritic",
            sourceUrl: "https://shinshadi-radar.vercel.app/"
        ),
        RadarArticle(
            id: "seed-ent-1",
            category: "entertainment",
            subCategory: "manhwa",
            isBreaking: false,
            date: "2026-12-15",
            publishedAt: ISO8601DateFormatter.radarStandard.string(from: Date().addingTimeInterval(-600)),
            dateLabel: "قسم الترفيه",
            readTime: "دقيقتان",
            title: "الترفيه الشامل: السينما والأفلام + الأنمي + المانجا والمانهوا الكورية",
            excerpt: "تابع أحدث أخبار شباك التذاكر وعروض الأنمي وإصدارات المانجا والمانهوا الكورية في مكان واحد.",
            keyPoints: ["تغطية شاملة للأنمي والمانجا والمانهوا والسينما."],
            body: ["يجمع قسم الترفيه بين السينما والأنمي والمانجا والمانهوا الكورية مع فلاتر فرعية سريعة."],
            tags: ["ترفيه", "أنمي", "مانجا", "مانهوا"],
            image: "./images/anime.jpg",
            source: "Crunchyroll العربية",
            sourceUrl: "https://shinshadi-radar.vercel.app/"
        ),
    ]
}

// MARK: - ISO8601 Formatters

public extension ISO8601DateFormatter {
    nonisolated(unsafe) static let radarFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    nonisolated(unsafe) static let radarStandard: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
}
