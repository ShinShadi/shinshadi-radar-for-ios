import Foundation
import SwiftUI
import Observation

@MainActor
@Observable
final class RadarViewModel {
    // MARK: Feed State
    var articles: [RadarArticle] = []
    var userArticles: [RadarArticle] = []
    var bookmarks: Set<String> = []
    var shareCounts: [String: Int] = [:]

    // MARK: Filters & Search
    var activeCategory: RadarCategory = .all
    var activeSubFilter: String = "all"
    var searchQuery: String = ""
    var sortOption: RadarSortOption = .newest
    var showBookmarksOnly: Bool = false

    // MARK: UI & Navigation State
    var isDarkMode: Bool = true
    var showWebMode: Bool = false
    var selectedArticle: RadarArticle?
    var shareStudioArticle: RadarArticle?
    var showPublishSheet: Bool = false
    var toastMessage: String?

    // MARK: Sync Telemetry
    var isRefreshing: Bool = false
    var lastUpdatedAt: Date?
    var sourcesOk: Int?
    var sourcesTotal: Int?
    var nextRefreshAt: Date = Date().addingTimeInterval(RadarConfig.autoRefreshInterval)
    var countdownText: String = "05:00"

    private var timerTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    init() {
        self.bookmarks = RadarStore.shared.loadBookmarks()
        self.shareCounts = RadarStore.shared.loadShareCounts()
        self.userArticles = RadarStore.shared.loadUserArticles()

        if let cached = RadarStore.shared.loadCachedResponse(), !cached.articles.isEmpty {
            self.articles = mergeArticles(user: userArticles, live: cached.articles)
            self.lastUpdatedAt = cached.updatedDate
            self.sourcesOk = cached.sourcesOk
            self.sourcesTotal = cached.sourcesTotal
        } else {
            self.articles = mergeArticles(user: userArticles, live: RadarArticle.fallbackSamples)
        }

        startCountdownLoop()
    }

    // MARK: Computed Collections

    var breakingArticles: [RadarArticle] {
        let breaking = articles.filter { $0.isBreaking == true }
        return breaking.isEmpty ? Array(articles.prefix(6)) : breaking
    }

    var filteredArticles: [RadarArticle] {
        var list = articles

        if activeCategory != .all {
            list = list.filter { $0.radarCategory == activeCategory }
        }

        if activeSubFilter != "all" && !showBookmarksOnly {
            if activeSubFilter.hasPrefix("platform:") {
                let plat = String(activeSubFilter.dropFirst("platform:".count))
                list = list.filter { $0.ratingPlatform?.lowercased() == plat }
            } else {
                list = list.filter { $0.subCategory == activeSubFilter }
            }
        }

        if showBookmarksOnly {
            list = list.filter { bookmarks.contains($0.id) }
        }

        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            list = list.filter { art in
                art.title.lowercased().contains(q)
                    || art.excerpt.lowercased().contains(q)
                    || (art.source?.lowercased().contains(q) ?? false)
                    || (art.tags?.contains(where: { $0.lowercased().contains(q) }) ?? false)
            }
        }

        switch sortOption {
        case .newest:
            list.sort { $0.publishedDate > $1.publishedDate }
        case .score:
            list.sort { $0.scorePercent > $1.scorePercent }
        case .shared:
            list.sort { shareCount(for: $0) > shareCount(for: $1) }
        }

        return list
    }

    var heroArticle: RadarArticle? {
        let list = filteredArticles
        if activeCategory == .all && !showBookmarksOnly && searchQuery.isEmpty {
            return list.first(where: { $0.isFeatured == true }) ?? list.first
        }
        return list.first
    }

    var gridArticles: [RadarArticle] {
        guard let hero = heroArticle else { return filteredArticles }
        return filteredArticles.filter { $0.id != hero.id }
    }

    func count(for category: RadarCategory) -> Int {
        if category == .all { return articles.count }
        return articles.filter { $0.radarCategory == category }.count
    }

    func ratingCount(for platform: RatingPlatformStyle) -> Int {
        articles.filter { $0.radarCategory == .reviews && $0.platformStyle == platform }.count
    }

    func isBookmarked(_ article: RadarArticle) -> Bool {
        bookmarks.contains(article.id)
    }

    func shareCount(for article: RadarArticle) -> Int {
        (article.shares ?? 0) + (shareCounts[article.id] ?? 0)
    }

    // MARK: Actions

    func initialLoad() async {
        await refresh(manual: false, silent: true)
    }

    func refreshIfDue() {
        if !isRefreshing && Date() >= nextRefreshAt {
            Task { await refresh(manual: false, silent: false) }
        }
    }

    func refresh(manual: Bool, silent: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer {
            isRefreshing = false
            nextRefreshAt = Date().addingTimeInterval(RadarConfig.autoRefreshInterval)
            updateCountdownText()
        }

        let prevIds = Set(articles.map(\.id))
        do {
            let response = try await RadarAPIClient.shared.fetchLiveFeed(forceFresh: manual)
            if !response.articles.isEmpty {
                let merged = mergeArticles(user: userArticles, live: response.articles)
                let newCount = response.articles.filter { !prevIds.contains($0.id) }.count
                self.articles = merged
                self.lastUpdatedAt = response.updatedDate
                self.sourcesOk = response.sourcesOk
                self.sourcesTotal = response.sourcesTotal
                RadarStore.shared.reloadSystemExtensions()

                if manual {
                    showToast(newCount > 0 ? "تم التحديث — \(newCount) خبر وتقييم جديد!" : "جميع الأخبار والتقييمات محدثة ✓")
                } else if !silent && !prevIds.isEmpty && newCount > 0 {
                    showToast("تحديث تلقائي: \(newCount) مادة جديدة في الرادار")
                }
            } else if manual {
                showToast("تعذر جلب تحديثات جديدة حالياً")
            }
        } catch {
            if manual {
                showToast("تعذر الاتصال بخادم الرادار حالياً")
            }
        }
    }

    func selectCategory(_ category: RadarCategory) {
        activeCategory = category
        activeSubFilter = "all"
        showBookmarksOnly = false
        showWebMode = false
    }

    func resetFilters() {
        activeCategory = .all
        activeSubFilter = "all"
        showBookmarksOnly = false
        searchQuery = ""
    }

    func toggleBookmark(_ article: RadarArticle) {
        if bookmarks.contains(article.id) {
            bookmarks.remove(article.id)
            showToast("تمت الإزالة من المحفوظات")
        } else {
            bookmarks.insert(article.id)
            showToast("تم الحفظ في المحفوظات ✓")
        }
        RadarStore.shared.saveBookmarks(bookmarks)
    }

    func incrementShareCount(for article: RadarArticle) {
        shareCounts[article.id, default: 0] += 1
        RadarStore.shared.saveShareCounts(shareCounts)
    }

    func publishLocalArticle(
        category: RadarCategory,
        title: String,
        excerpt: String,
        bodyText: String,
        score: Double?,
        tagsText: String,
        isBreaking: Bool
    ) {
        let tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "") }
            .filter { !$0.isEmpty }

        let nowISO = ISO8601DateFormatter.radarStandard.string(from: Date())
        let article = RadarArticle(
            id: "art-\(Int(Date().timeIntervalSince1970))",
            category: category.rawValue,
            subCategory: category == .reviews ? "game-review" : category == .cars ? "car-news" : "news",
            score: score,
            scoreScale: score.map { $0 <= 10 ? "10" : "100" },
            verdict: score != nil ? "تقييم ShinShadi" : nil,
            isBreaking: isBreaking,
            isFeatured: false,
            date: String(nowISO.prefix(10)),
            publishedAt: nowISO,
            dateLabel: "اليوم",
            readTime: "دقيقتان",
            title: title,
            excerpt: excerpt,
            keyPoints: [excerpt],
            body: bodyText.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
            tags: tags.isEmpty ? ["ShinShadi_Radar"] : tags,
            image: category.fallbackImagePath,
            source: "ShinShadi Radar",
            sourceUrl: RadarConfig.siteBaseURL.absoluteString,
            shares: 0,
            isLive: false
        )

        userArticles.insert(article, at: 0)
        articles.insert(article, at: 0)
        RadarStore.shared.saveUserArticles(userArticles)
        showToast("تم نشر الخبر في ShinShadi Radar!")
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                toastMessage = nil
            }
        }
    }

    // MARK: Deep Links & Control Center Routing

    func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == RadarConfig.urlScheme else { return }
        let host = url.host?.lowercased() ?? ""
        let pathComponent = url.pathComponents.dropFirst().first

        switch host {
        case "article":
            if let id = pathComponent, let found = articles.first(where: { $0.id == id }) {
                showWebMode = false
                selectedArticle = found
            } else if let id = pathComponent {
                Task {
                    await refresh(manual: false, silent: true)
                    if let found = articles.first(where: { $0.id == id }) {
                        showWebMode = false
                        selectedArticle = found
                    }
                }
            }
        case "category":
            if let raw = pathComponent, let cat = RadarCategory(rawValue: raw) {
                selectCategory(cat)
            }
        case "breaking":
            showWebMode = false
            activeCategory = .all
            showBookmarksOnly = false
            if let latest = breakingArticles.first {
                selectedArticle = latest
            }
        case "refresh":
            Task { await refresh(manual: true) }
        default:
            showWebMode = false
        }
    }

    func consumePendingIntentRoute() {
        guard let route = RadarStore.shared.consumePendingRoute() else { return }
        switch route.kind {
        case .category:
            if let raw = route.value, let cat = RadarCategory(rawValue: raw) {
                selectCategory(cat)
            }
        case .breaking:
            showWebMode = false
            activeCategory = .all
            showBookmarksOnly = false
            if let latest = breakingArticles.first {
                selectedArticle = latest
            }
        case .article:
            if let id = route.value, let found = articles.first(where: { $0.id == id }) {
                showWebMode = false
                selectedArticle = found
            }
        case .refresh:
            Task { await refresh(manual: true) }
        }
    }

    // MARK: Private Helpers

    private func mergeArticles(user: [RadarArticle], live: [RadarArticle]) -> [RadarArticle] {
        var seen = Set<String>()
        var result: [RadarArticle] = []
        for item in user + live {
            if seen.insert(item.id).inserted {
                result.append(item)
            }
        }
        return result
    }

    private func startCountdownLoop() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self else { return }
                if !self.isRefreshing && Date() >= self.nextRefreshAt {
                    await self.refresh(manual: false, silent: false)
                } else {
                    self.updateCountdownText()
                }
            }
        }
    }

    private func updateCountdownText() {
        let remaining = max(0, Int(nextRefreshAt.timeIntervalSinceNow))
        let mins = remaining / 60
        let secs = remaining % 60
        countdownText = String(format: "%02d:%02d", mins, secs)
    }
}
