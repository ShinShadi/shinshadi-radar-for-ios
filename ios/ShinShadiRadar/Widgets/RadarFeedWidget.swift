import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline Entry

struct RadarFeedEntry: TimelineEntry {
    let date: Date
    let category: RadarCategory
    let articles: [RadarArticle]
    let totalCount: Int
    let updatedAt: Date
}

// MARK: - Timeline Provider

struct RadarFeedProvider: AppIntentTimelineProvider {
    typealias Entry = RadarFeedEntry
    typealias Intent = RadarCategoryWidgetIntent

    func placeholder(in context: Context) -> RadarFeedEntry {
        RadarFeedEntry(
            date: Date(),
            category: .all,
            articles: RadarArticle.fallbackSamples,
            totalCount: RadarArticle.fallbackSamples.count,
            updatedAt: Date()
        )
    }

    func snapshot(for configuration: RadarCategoryWidgetIntent, in context: Context) async -> RadarFeedEntry {
        let cached = RadarStore.shared.loadCachedResponse()
        let source = cached?.articles ?? RadarArticle.fallbackSamples
        return makeEntry(articles: source, category: configuration.category, updatedAt: cached?.updatedDate ?? Date())
    }

    func timeline(for configuration: RadarCategoryWidgetIntent, in context: Context) async -> Timeline<RadarFeedEntry> {
        let response = await RadarAPIClient.shared.fetchOrCached(forceFresh: false)
        let entry = makeEntry(
            articles: response.articles,
            category: configuration.category,
            updatedAt: response.updatedDate
        )
        let nextRefresh = Calendar.current.date(
            byAdding: .minute,
            value: RadarConfig.widgetRefreshMinutes,
            to: Date()
        ) ?? Date().addingTimeInterval(900)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func makeEntry(articles: [RadarArticle], category: RadarCategory, updatedAt: Date) -> RadarFeedEntry {
        let filtered: [RadarArticle]
        if category == .all {
            let breaking = articles.filter { $0.isBreaking == true }
            filtered = breaking.isEmpty ? articles : (breaking + articles.filter { $0.isBreaking != true })
        } else {
            filtered = articles.filter { $0.radarCategory == category }
        }
        return RadarFeedEntry(
            date: Date(),
            category: category,
            articles: Array(filtered.prefix(6)),
            totalCount: filtered.count,
            updatedAt: updatedAt
        )
    }
}

// MARK: - Widget Definition

struct RadarFeedWidget: Widget {
    static let kind = "com.shinshadi.radar.feedWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: Self.kind,
            intent: RadarCategoryWidgetIntent.self,
            provider: RadarFeedProvider()
        ) { entry in
            RadarFeedWidgetView(entry: entry)
                .environment(\.layoutDirection, .rightToLeft)
                .containerBackground(for: .widget) {
                    RadarTheme.obsidian
                }
        }
        .configurationDisplayName("ShinShadi Radar")
        .description("أحدث أخبار ألعاب الفيديو والتقييمات والترفيه والـ PC والسيارات مباشرة على شاشتك.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
        ])
    }
}

// MARK: - Widget Views

private struct RadarFeedWidgetView: View {
    let entry: RadarFeedEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .systemLarge:
            largeView
        case .accessoryRectangular:
            lockScreenRectangular
        case .accessoryInline:
            lockScreenInline
        case .accessoryCircular:
            lockScreenCircular
        default:
            mediumView
        }
    }

    // MARK: Small Home Screen Widget

    private var smallView: some View {
        let top = entry.articles.first ?? RadarArticle.fallbackSamples[0]
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(RadarTheme.crimson)
                    .frame(width: 6, height: 6)
                Text("RADAR")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(RadarTheme.volt)
                Spacer()
                if let score = top.formattedScore {
                    Text(score)
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(RadarTheme.obsidian)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(RadarTheme.volt)
                } else {
                    Text(entry.category.tacticalCode)
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(RadarTheme.signal)
                }
            }

            Text(top.radarCategory.arabicLabel)
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(top.radarCategory.foregroundOnBadge)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(top.radarCategory.accentColor)

            Text(top.title)
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(.white)
                .lineLimit(4)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            HStack {
                Text(top.source ?? "ShinShadi")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(RadarTheme.volt)
                    .lineLimit(1)
                Spacer()
                Text(entry.updatedAt, style: .time)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .widgetURL(top.deepLinkURL)
    }

    // MARK: Medium Home Screen Widget (Interactive Refresh)

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 8) {
            widgetHUDHeader

            ForEach(entry.articles.prefix(2)) { article in
                Link(destination: article.deepLinkURL) {
                    HStack(alignment: .center, spacing: 8) {
                        Rectangle()
                            .fill(article.radarCategory.accentColor)
                            .frame(width: 3, height: 34)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(article.title)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            HStack(spacing: 5) {
                                Text(article.source ?? "ShinShadi Radar")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(RadarTheme.volt)
                                Text("•")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.white.opacity(0.4))
                                Text(article.dateLabel ?? "")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }

                        Spacer(minLength: 4)

                        if let score = article.formattedScore {
                            Text(score)
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(RadarTheme.obsidian)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(RadarTheme.volt)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Large Home Screen Widget (Interactive Refresh + 5 Headlines)

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            widgetHUDHeader

            if let first = entry.articles.first {
                Link(destination: first.deepLinkURL) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(first.radarCategory.arabicLabel)
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(first.radarCategory.foregroundOnBadge)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(first.radarCategory.accentColor)
                            if let score = first.formattedScore {
                                Text("★ \(score)")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(RadarTheme.obsidian)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(RadarTheme.volt)
                            }
                            Spacer()
                            Text(first.source ?? "")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(RadarTheme.signal)
                        }

                        Text(first.title)
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text(first.excerpt)
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RadarTheme.panel)
                    .overlay(Rectangle().stroke(RadarTheme.borderVolt, lineWidth: 1))
                }
            }

            ForEach(entry.articles.dropFirst().prefix(4)) { article in
                Link(destination: article.deepLinkURL) {
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(article.radarCategory.accentColor)
                            .frame(width: 3, height: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(article.title)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text("\(article.source ?? "Radar") • \(article.dateLabel ?? "")")
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.55))
                        }

                        Spacer(minLength: 4)

                        if let score = article.formattedScore {
                            Text(score)
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundStyle(RadarTheme.volt)
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: Lock Screen Widgets

    private var lockScreenRectangular: some View {
        let top = entry.articles.first ?? RadarArticle.fallbackSamples[0]
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 9, weight: .bold))
                Text("SHINSHADI // \(entry.category.tacticalCode)")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                if let score = top.formattedScore {
                    Text(score)
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                }
            }
            Text(top.title)
                .font(.system(size: 11, weight: .bold))
                .lineLimit(2)
        }
        .widgetURL(top.deepLinkURL)
    }

    private var lockScreenInline: some View {
        let top = entry.articles.first ?? RadarArticle.fallbackSamples[0]
        return Label {
            Text(top.title)
        } icon: {
            Image(systemName: "dot.radiowaves.left.and.right")
        }
        .widgetURL(top.deepLinkURL)
    }

    private var lockScreenCircular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Image(systemName: entry.category.sfSymbol)
                    .font(.system(size: 14, weight: .bold))
                Text("\(entry.totalCount)")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
            }
        }
        .widgetURL(RadarConfig.categoryDeepLink(entry.category))
    }

    // MARK: Shared HUD Header

    private var widgetHUDHeader: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(RadarTheme.crimson)
                    .frame(width: 6, height: 6)
                Text("SHINSHADI // \(entry.category.arabicLabel)")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(RadarTheme.obsidian)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(RadarTheme.volt)
            .clipShape(ChamferedShape(cut: 5))

            Spacer()

            Text(entry.updatedAt, style: .time)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))

            Button(intent: RefreshRadarIntent()) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(RadarTheme.volt)
                    .padding(4)
                    .background(RadarTheme.panel)
                    .overlay(Rectangle().stroke(RadarTheme.borderVolt, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }
}
