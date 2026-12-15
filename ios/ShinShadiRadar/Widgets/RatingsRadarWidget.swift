import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Dedicated Critic Ratings Widget (Metacritic • OpenCritic • RT • IMDb)

struct RatingsWidgetEntry: TimelineEntry {
    let date: Date
    let reviews: [RadarArticle]
    let updatedAt: Date
}

struct RatingsWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> RatingsWidgetEntry {
        let samples = RadarArticle.fallbackSamples.filter { $0.radarCategory == .reviews }
        return RatingsWidgetEntry(date: Date(), reviews: samples, updatedAt: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (RatingsWidgetEntry) -> Void) {
        let cached = RadarStore.shared.loadCachedResponse()
        let reviews = (cached?.articles ?? RadarArticle.fallbackSamples)
            .filter { $0.radarCategory == .reviews && $0.score != nil }
        completion(RatingsWidgetEntry(date: Date(), reviews: Array(reviews.prefix(4)), updatedAt: cached?.updatedDate ?? Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RatingsWidgetEntry>) -> Void) {
        Task {
            let response = await RadarAPIClient.shared.fetchOrCached(forceFresh: false)
            let reviews = response.articles.filter { $0.radarCategory == .reviews && $0.score != nil }
            let entry = RatingsWidgetEntry(
                date: Date(),
                reviews: Array(reviews.prefix(4)),
                updatedAt: response.updatedDate
            )
            let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

struct RatingsRadarWidget: Widget {
    static let kind = "com.shinshadi.radar.ratingsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: RatingsWidgetProvider()) { entry in
            RatingsRadarWidgetView(entry: entry)
                .environment(\.layoutDirection, .rightToLeft)
                .containerBackground(for: .widget) {
                    RadarTheme.obsidian
                }
        }
        .configurationDisplayName("تقييمات ShinShadi Radar")
        .description("أحدث تقييمات الألعاب والأفلام من Metacritic و OpenCritic و Rotten Tomatoes و IMDb.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct RatingsRadarWidgetView: View {
    let entry: RatingsWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallRatingsView
        case .accessoryRectangular:
            lockScreenRatingsView
        default:
            mediumRatingsView
        }
    }

    private var smallRatingsView: some View {
        let top = entry.reviews.first ?? RadarArticle.fallbackSamples[1]
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(top.platformStyle?.label ?? "SCORES")
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundStyle(top.platformStyle?.foregroundColor ?? RadarTheme.obsidian)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(top.platformStyle?.backgroundColor ?? RadarTheme.volt)
                Spacer()
            }

            Text(top.formattedScore ?? "94/100")
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundStyle(RadarTheme.volt)

            Text(top.cleanTitle ?? top.title)
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(.white)
                .lineLimit(2)

            Spacer(minLength: 0)

            if let verdict = top.verdict {
                Text(verdict)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(RadarTheme.signal)
                    .lineLimit(1)
            }
        }
        .widgetURL(top.deepLinkURL)
    }

    private var mediumRatingsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CRITIC SCORES // تقييمات حية")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(RadarTheme.volt)
                Spacer()
                Button(intent: RefreshRadarIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(RadarTheme.volt)
                }
                .buttonStyle(.plain)
            }

            ForEach(entry.reviews.prefix(3)) { item in
                Link(destination: item.deepLinkURL) {
                    HStack(spacing: 8) {
                        Text(item.formattedScore ?? "-")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(item.platformStyle?.foregroundColor ?? RadarTheme.obsidian)
                            .frame(width: 52)
                            .padding(.vertical, 4)
                            .background(item.platformStyle?.backgroundColor ?? RadarTheme.volt)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.cleanTitle ?? item.title)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(item.platformStyle?.label ?? item.source ?? "REVIEW")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.6))
                        }

                        Spacer(minLength: 0)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var lockScreenRatingsView: some View {
        let top = entry.reviews.first ?? RadarArticle.fallbackSamples[1]
        return VStack(alignment: .leading, spacing: 2) {
            Text("\(top.platformStyle?.label ?? "SCORE") • \(top.formattedScore ?? "")")
                .font(.system(size: 10, weight: .black, design: .monospaced))
            Text(top.cleanTitle ?? top.title)
                .font(.system(size: 11, weight: .bold))
                .lineLimit(2)
        }
        .widgetURL(top.deepLinkURL)
    }
}
