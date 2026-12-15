import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: RadarViewModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .bottom) {
            TacticalGridBackground()

            VStack(spacing: 0) {
                HazardStripeView(height: 4)
                breakingHUDStrip
                topHeaderBar

                if viewModel.showWebMode {
                    WebRadarView(url: RadarConfig.siteBaseURL)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    categoryNavigationStrip
                    if !viewModel.activeCategory.subFilters.isEmpty && !viewModel.showBookmarksOnly {
                        subFilterStrip
                    }
                    mainFeedScrollView
                }
            }

            if let toast = viewModel.toastMessage {
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(RadarTheme.volt)
                        .frame(width: 7, height: 7)
                    Text(toast)
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(RadarTheme.volt)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(RadarTheme.obsidian)
                .overlay(ChamferedShape(cut: 8).stroke(RadarTheme.volt, lineWidth: 1.2))
                .clipShape(ChamferedShape(cut: 8))
                .shadow(color: RadarTheme.volt.opacity(0.2), radius: 12, y: 4)
                .padding(.bottom, 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(item: $viewModel.selectedArticle) { article in
            ArticleDetailSheet(article: article, viewModel: viewModel)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
        }
        .sheet(item: $viewModel.shareStudioArticle) { article in
            ShareStudioSheet(article: article, viewModel: viewModel)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
        }
        .sheet(isPresented: $viewModel.showPublishSheet) {
            PublishArticleSheet(viewModel: viewModel)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
        }
    }

    // MARK: - Breaking HUD Ticker Strip

    private var breakingHUDStrip: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(RadarTheme.crimson)
                    .frame(width: 7, height: 7)
                Text("عاجل // RADAR")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(RadarTheme.obsidian)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(RadarTheme.volt)
            .clipShape(ChamferedShape(cut: 6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.breakingArticles.prefix(8)) { item in
                        Button {
                            viewModel.selectedArticle = item
                        } label: {
                            HStack(spacing: 6) {
                                Text("[\(item.radarCategory.arabicLabel)]")
                                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(RadarTheme.volt)
                                if let score = item.formattedScore {
                                    Text(score)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(RadarTheme.volt)
                                        .padding(.horizontal, 4)
                                        .background(RadarTheme.volt.opacity(0.15))
                                }
                                Text(item.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }

            HStack(spacing: 5) {
                Text(viewModel.countdownText)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(RadarTheme.volt)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RadarTheme.volt.opacity(0.12))
                    .overlay(Rectangle().stroke(RadarTheme.volt.opacity(0.35), lineWidth: 1))

                Button {
                    Task { await viewModel.refresh(manual: true) }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(viewModel.isRefreshing ? RadarTheme.volt : .white)
                        .rotationEffect(.degrees(viewModel.isRefreshing ? 360 : 0))
                        .animation(viewModel.isRefreshing ? .linear(duration: 0.9).repeatForever(autoreverses: false) : .default, value: viewModel.isRefreshing)
                        .padding(5)
                        .background(RadarTheme.panel)
                        .overlay(Rectangle().stroke(Color.white.opacity(0.15), lineWidth: 1))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color(hex: "#090B10"))
        .overlay(alignment: .bottom) {
            Rectangle().fill(RadarTheme.volt.opacity(0.25)).frame(height: 1)
        }
    }

    // MARK: - Top Brand & Search Header

    private var topHeaderBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    viewModel.resetFilters()
                    viewModel.showWebMode = false
                } label: {
                    HStack(spacing: 8) {
                        Image("BrandLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 36)
                            .padding(.horizontal, colorScheme == .dark ? 0 : 6)
                            .padding(.vertical, colorScheme == .dark ? 0 : 3)
                            .background(colorScheme == .dark ? Color.clear : RadarTheme.obsidian)
                            .clipShape(ChamferedShape(cut: 6))
                    }
                }

                Spacer()

                Button {
                    viewModel.showPublishSheet = true
                } label: {
                    Label("نشر", systemImage: "plus")
                        .font(.caption.weight(.black))
                        .foregroundStyle(colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.volt)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                        .clipShape(ChamferedShape(cut: 6))
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.showWebMode.toggle()
                    }
                } label: {
                    Image(systemName: viewModel.showWebMode ? "rectangle.grid.1x2.fill" : "globe")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(viewModel.showWebMode ? RadarTheme.obsidian : (colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian))
                        .frame(width: 34, height: 34)
                        .background(viewModel.showWebMode ? RadarTheme.volt : (colorScheme == .dark ? RadarTheme.carbon : .white))
                        .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                }
                .accessibilityLabel(viewModel.showWebMode ? "الوضع الأصلي" : "عرض الموقع")

                Button {
                    viewModel.isDarkMode.toggle()
                } label: {
                    Image(systemName: viewModel.isDarkMode ? "sun.max.fill" : "moon.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(viewModel.isDarkMode ? RadarTheme.volt : RadarTheme.obsidian)
                        .frame(width: 34, height: 34)
                        .background(colorScheme == .dark ? RadarTheme.carbon : .white)
                        .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                }
            }

            if !viewModel.showWebMode {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                    TextField("ابحث في الأخبار، التقييمات، المانهوا، السيارات...", text: $viewModel.searchQuery)
                        .font(.subheadline)
                        .textInputAutocapitalization(.never)
                    if !viewModel.searchQuery.isEmpty {
                        Button {
                            viewModel.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(colorScheme == .dark ? RadarTheme.carbon : .white)
                .overlay(Rectangle().stroke(colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.15), lineWidth: 1))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background((colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.ceramic).opacity(0.95))
    }

    // MARK: - Category Tabs + Bookmarks + Sort

    private var categoryNavigationStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(RadarCategory.allCases) { category in
                    let isActive = viewModel.activeCategory == category && !viewModel.showBookmarksOnly
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            viewModel.selectCategory(category)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: category.sfSymbol)
                                .font(.system(size: 11, weight: .bold))
                            Text(category.arabicLabel)
                                .font(.caption.weight(.black))
                            Text("\(viewModel.count(for: category))")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(isActive ? Color.black.opacity(0.18) : Color.secondary.opacity(0.16))
                        }
                        .foregroundStyle(
                            isActive
                                ? (colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.volt)
                                : (colorScheme == .dark ? .white : RadarTheme.obsidian)
                        )
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(
                            isActive
                                ? (colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                                : (colorScheme == .dark ? RadarTheme.carbon : .white)
                        )
                        .clipShape(ChamferedShape(cut: 7))
                        .overlay(
                            ChamferedShape(cut: 7)
                                .stroke(isActive ? RadarTheme.volt : RadarTheme.borderDark, lineWidth: 1)
                        )
                    }
                }

                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.showBookmarksOnly.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.showBookmarksOnly ? "bookmark.fill" : "bookmark")
                            .font(.caption.weight(.bold))
                        Text("المحفوظات")
                            .font(.caption.weight(.black))
                        Text("\(viewModel.bookmarks.count)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(viewModel.showBookmarksOnly ? RadarTheme.volt : .primary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(viewModel.showBookmarksOnly ? RadarTheme.obsidian : (colorScheme == .dark ? RadarTheme.carbon : .white))
                    .overlay(Rectangle().stroke(viewModel.showBookmarksOnly ? RadarTheme.volt : RadarTheme.borderDark, lineWidth: 1))
                }

                Menu {
                    ForEach(RadarSortOption.allCases) { option in
                        Button {
                            viewModel.sortOption = option
                        } label: {
                            HStack {
                                Text(option.arabicLabel)
                                if viewModel.sortOption == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.caption2.weight(.bold))
                        Text(viewModel.sortOption.arabicLabel)
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(colorScheme == .dark ? RadarTheme.carbon : .white)
                    .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .background((colorScheme == .dark ? Color(hex: "#0A0C12") : .white).opacity(0.92))
        .overlay(alignment: .bottom) {
            Rectangle().fill(RadarTheme.borderDark).frame(height: 1)
        }
    }

    // MARK: - Sub-Filter Strip

    private var subFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Text("FILTER://")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)

                ForEach(viewModel.activeCategory.subFilters) { filter in
                    let active = viewModel.activeSubFilter == filter.id
                    Button {
                        viewModel.activeSubFilter = filter.id
                    } label: {
                        Text(filter.label)
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(active ? RadarTheme.obsidian : .primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(active ? RadarTheme.signal : (colorScheme == .dark ? RadarTheme.carbon : .white))
                            .overlay(Rectangle().stroke(active ? RadarTheme.signal : RadarTheme.borderDark, lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
        }
        .background(colorScheme == .dark ? Color(hex: "#080A0F") : Color(hex: "#E6E8E0"))
    }

    // MARK: - Main Scrollable Feed

    private var mainFeedScrollView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                telemetryStrip

                if viewModel.activeCategory == .reviews && !viewModel.showBookmarksOnly {
                    ratingsOverviewBanner
                }

                if let hero = viewModel.heroArticle {
                    HeroArticleCard(article: hero, viewModel: viewModel)
                }

                HStack {
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(colorScheme == .dark ? RadarTheme.volt : RadarTheme.crimson)
                            .frame(width: 9, height: 9)
                        Text(viewModel.showBookmarksOnly ? "الأخبار المحفوظة" : "أحدث إشارات الرادار")
                            .font(.headline.weight(.black))
                        Text("\(viewModel.filteredArticles.count)")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.volt)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                    }
                    Spacer()
                }
                .padding(.top, 4)

                if viewModel.filteredArticles.isEmpty {
                    emptyStateView
                } else {
                    ForEach(viewModel.gridArticles) { article in
                        ArticleFeedCard(article: article, viewModel: viewModel)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
        }
        .refreshable {
            await viewModel.refresh(manual: true)
        }
    }

    private var telemetryStrip: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text("SYS://LIVE_FEED")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                Text(lastUpdatedSummary)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let ok = viewModel.sourcesOk, let total = viewModel.sourcesTotal {
                Text("\(ok)/\(total) LIVE")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(RadarTheme.volt)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(RadarTheme.volt.opacity(0.12))
                    .overlay(Rectangle().stroke(RadarTheme.volt.opacity(0.35), lineWidth: 1))
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 10)
        .background(colorScheme == .dark ? RadarTheme.carbon : .white)
        .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
    }

    private var lastUpdatedSummary: String {
        guard let date = viewModel.lastUpdatedAt else {
            return "جاري الاتصال بمصادر الأخبار والتقييمات..."
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.timeStyle = .short
        return "آخر مزامنة: \(formatter.string(from: date)) • تحديث تلقائي كل 5 دقائق"
    }

    private var ratingsOverviewBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TELEMETRY // GLOBAL CRITIC SCORES")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(colorScheme == .dark ? RadarTheme.volt : RadarTheme.crimson)
            Text("رادار تقييمات الألعاب والسينما والأفلام")
                .font(.headline.weight(.black))
            HStack(spacing: 8) {
                platformChip(.metacritic)
                platformChip(.opencritic)
                platformChip(.rottentomatoes)
                platformChip(.imdb)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(colorScheme == .dark ? RadarTheme.carbon : .white)
        .clipShape(ChamferedShape(cut: 12))
        .overlay(ChamferedShape(cut: 12).stroke(RadarTheme.borderVolt, lineWidth: 1))
    }

    private func platformChip(_ platform: RatingPlatformStyle) -> some View {
        Button {
            viewModel.activeSubFilter = "platform:\(platform.rawValue)"
        } label: {
            VStack(spacing: 2) {
                Text(platform.label)
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .lineLimit(1)
                Text("\(viewModel.ratingCount(for: platform))")
                    .font(.system(size: 13, weight: .black, design: .monospaced))
            }
            .foregroundStyle(platform.foregroundColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(platform.backgroundColor)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Text("NO_SIGNAL_MATCH")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(RadarTheme.volt)
            Text("لا توجد نتائج مطابقة للبحث الحالي")
                .font(.headline.weight(.black))
            Button {
                viewModel.resetFilters()
            } label: {
                Text("عرض جميع الأخبار")
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(RadarTheme.obsidian)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(RadarTheme.volt)
                    .clipShape(ChamferedShape(cut: 8))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(colorScheme == .dark ? RadarTheme.carbon : .white)
        .overlay(Rectangle().strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6])).foregroundStyle(.secondary))
    }
}

// MARK: - Hero Card

private struct HeroArticleCard: View {
    let article: RadarArticle
    let viewModel: RadarViewModel

    var body: some View {
        Button {
            viewModel.selectedArticle = article
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    AsyncImage(url: article.resolvedImageURL) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFill()
                        default:
                            RadarTheme.panel
                                .overlay {
                                    Image(systemName: article.radarCategory.sfSymbol)
                                        .font(.largeTitle)
                                        .foregroundStyle(RadarTheme.volt.opacity(0.35))
                                }
                        }
                    }
                    .frame(height: 215)
                    .clipped()

                    LinearGradient(
                        colors: [.clear, RadarTheme.obsidian.opacity(0.92)],
                        startPoint: .center,
                        endPoint: .bottom
                    )

                    HStack {
                        Text(article.radarCategory.arabicLabel)
                            .font(.caption2.weight(.black))
                            .foregroundStyle(article.radarCategory.foregroundOnBadge)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(article.radarCategory.accentColor)
                            .clipShape(ChamferedShape(cut: 5))

                        if let score = article.formattedScore {
                            Text(score)
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .foregroundStyle(RadarTheme.obsidian)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(RadarTheme.volt)
                        }
                        Spacer()
                    }
                    .padding(12)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(article.title)
                        .font(.title3.weight(.black))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)

                    Text(article.excerpt)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)

                    HStack {
                        Text(article.source ?? "ShinShadi Radar")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(RadarTheme.volt)
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text(article.dateLabel ?? "")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        cardActionButtons
                    }
                    .padding(.top, 4)
                }
                .padding(14)
                .background(RadarTheme.carbon)
            }
            .clipShape(ChamferedShape(cut: 14))
            .overlay(ChamferedShape(cut: 14).stroke(RadarTheme.borderVolt, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    private var cardActionButtons: some View {
        HStack(spacing: 10) {
            Button {
                viewModel.toggleBookmark(article)
            } label: {
                Image(systemName: viewModel.isBookmarked(article) ? "bookmark.fill" : "bookmark")
                    .font(.subheadline)
                    .foregroundStyle(viewModel.isBookmarked(article) ? RadarTheme.volt : .white.opacity(0.75))
            }

            Button {
                viewModel.shareStudioArticle = article
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.subheadline)
                    .foregroundStyle(RadarTheme.signal)
            }
        }
    }
}

// MARK: - Feed Card

private struct ArticleFeedCard: View {
    let article: RadarArticle
    let viewModel: RadarViewModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button {
            viewModel.selectedArticle = article
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    AsyncImage(url: article.resolvedImageURL) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFill()
                        default:
                            RadarTheme.panel
                                .overlay {
                                    Image(systemName: article.radarCategory.sfSymbol)
                                        .foregroundStyle(RadarTheme.volt.opacity(0.4))
                                }
                        }
                    }
                    .frame(width: 96, height: 96)
                    .clipped()
                    .overlay(alignment: .bottomLeading) {
                        if let score = article.formattedScore {
                            Text(score)
                                .font(.system(size: 11, weight: .black, design: .monospaced))
                                .foregroundStyle(RadarTheme.obsidian)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(RadarTheme.volt)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(article.platformStyle?.label ?? article.radarCategory.arabicLabel)
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(article.platformStyle?.foregroundColor ?? article.radarCategory.foregroundOnBadge)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(article.platformStyle?.backgroundColor ?? article.radarCategory.accentColor)

                            if article.isBreaking == true {
                                Text("عاجل")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(RadarTheme.crimson)
                            }
                            Spacer()
                        }

                        Text(article.title)
                            .font(.subheadline.weight(.black))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        Text(article.excerpt)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }
                }
                .padding(12)

                HStack {
                    Text(article.source ?? "ShinShadi Radar")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(colorScheme == .dark ? RadarTheme.volt : RadarTheme.obsidian)
                    Text("•")
                        .foregroundStyle(.secondary)
                    Text(article.dateLabel ?? "")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Spacer()

                    HStack(spacing: 12) {
                        Button {
                            viewModel.toggleBookmark(article)
                        } label: {
                            Image(systemName: viewModel.isBookmarked(article) ? "bookmark.fill" : "bookmark")
                                .font(.caption)
                                .foregroundStyle(viewModel.isBookmarked(article) ? RadarTheme.volt : .secondary)
                        }

                        Button {
                            viewModel.shareStudioArticle = article
                        } label: {
                            Label("مشاركة", systemImage: "paperplane.fill")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(colorScheme == .dark ? RadarTheme.signal : RadarTheme.obsidian)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(colorScheme == .dark ? RadarTheme.panel.opacity(0.75) : Color.black.opacity(0.04))
            }
            .background(colorScheme == .dark ? RadarTheme.carbon : .white)
            .clipShape(ChamferedShape(cut: 10))
            .overlay(ChamferedShape(cut: 10).stroke(RadarTheme.borderDark, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
