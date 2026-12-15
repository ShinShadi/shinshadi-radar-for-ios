import SwiftUI
import SafariServices

// MARK: - Article Reader Sheet

struct ArticleDetailSheet: View {
    let article: RadarArticle
    let viewModel: RadarViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var showSafari = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    AsyncImage(url: article.resolvedImageURL) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFill()
                        default:
                            RadarTheme.panel
                        }
                    }
                    .frame(height: 220)
                    .frame(maxWidth: .infinity)
                    .clipped()

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            Text(article.platformStyle?.label ?? article.radarCategory.arabicLabel)
                                .font(.caption.weight(.black))
                                .foregroundStyle(article.platformStyle?.foregroundColor ?? article.radarCategory.foregroundOnBadge)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(article.platformStyle?.backgroundColor ?? article.radarCategory.accentColor)

                            if let score = article.formattedScore {
                                Text("★ \(score)")
                                    .font(.system(size: 13, weight: .black, design: .monospaced))
                                    .foregroundStyle(RadarTheme.obsidian)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(RadarTheme.volt)
                            }

                            Spacer()
                            Text(article.dateLabel ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Text(article.title)
                            .font(.title2.weight(.black))
                            .fixedSize(horizontal: false, vertical: true)

                        if let verdict = article.verdict {
                            HStack(spacing: 8) {
                                Text("الحكم النقدي:")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                Text(verdict)
                                    .font(.caption.weight(.black))
                                    .foregroundStyle(RadarTheme.volt)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RadarTheme.panel)
                            .overlay(Rectangle().stroke(RadarTheme.borderVolt, lineWidth: 1))
                        }

                        if let points = article.keyPoints, !points.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("أبرز النقاط // KEY INTEL")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundStyle(RadarTheme.volt)

                                ForEach(points, id: \.self) { point in
                                    HStack(alignment: .top, spacing: 8) {
                                        Rectangle()
                                            .fill(RadarTheme.volt)
                                            .frame(width: 6, height: 6)
                                            .padding(.top, 6)
                                        Text(point)
                                            .font(.subheadline.weight(.semibold))
                                    }
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(colorScheme == .dark ? RadarTheme.panel : Color.black.opacity(0.05))
                            .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(article.body ?? [article.excerpt], id: \.self) { paragraph in
                                Text(paragraph)
                                    .font(.body)
                                    .lineSpacing(6)
                            }
                        }

                        if let tags = article.tags, !tags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(tags, id: \.self) { tag in
                                        Text("#\(tag)")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(RadarTheme.signal)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(RadarTheme.signal.opacity(0.12))
                                    }
                                }
                            }
                        }

                        // Action Bar
                        HStack(spacing: 10) {
                            if article.resolvedSourceURL != nil {
                                Button {
                                    showSafari = true
                                } label: {
                                    Label("المصدر الأصلي", systemImage: "safari.fill")
                                        .font(.subheadline.weight(.black))
                                        .foregroundStyle(RadarTheme.obsidian)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RadarTheme.volt)
                                        .clipShape(ChamferedShape(cut: 8))
                                }
                            }

                            Button {
                                viewModel.shareStudioArticle = article
                            } label: {
                                Label("X / واتساب", systemImage: "paperplane.fill")
                                    .font(.subheadline.weight(.black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(RadarTheme.panel)
                                    .overlay(Rectangle().stroke(RadarTheme.signal, lineWidth: 1))
                            }

                            ShareLink(item: article.buildShareText(platform: .whatsapp)) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(RadarTheme.volt)
                                    .padding(12)
                                    .background(RadarTheme.panel)
                                    .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                            }
                        }
                        .padding(.top, 6)
                    }
                    .padding(16)
                }
            }
            .background(colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.ceramic)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        viewModel.toggleBookmark(article)
                    } label: {
                        Image(systemName: viewModel.isBookmarked(article) ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(RadarTheme.volt)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showSafari) {
                if let url = article.resolvedSourceURL {
                    SafariView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }
}

// MARK: - Smart Share Studio Sheet (X & WhatsApp)

struct ShareStudioSheet: View {
    let article: RadarArticle
    let viewModel: RadarViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var platform: SharePlatform = .x
    @State private var shareText: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Picker("المنصة", selection: $platform) {
                    Text("منصة X").tag(SharePlatform.x)
                    Text("واتساب").tag(SharePlatform.whatsapp)
                }
                .pickerStyle(.segmented)
                .onChange(of: platform) { _, newValue in
                    shareText = article.buildShareText(platform: newValue)
                }

                HStack {
                    Text("النص الجاهز للنشر (قابل للتعديل)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(shareText.count) حرف")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(platform == .x && shareText.count > 280 ? RadarTheme.crimson : .secondary)
                }

                TextEditor(text: $shareText)
                    .font(.subheadline)
                    .frame(minHeight: 160)
                    .padding(8)
                    .scrollContentBackground(.hidden)
                    .background(RadarTheme.obsidian)
                    .overlay(Rectangle().stroke(RadarTheme.borderVolt, lineWidth: 1))

                HStack(spacing: 10) {
                    Button {
                        launchPlatformShare()
                    } label: {
                        Text(platform == .x ? "نشر على X الآن" : "إرسال عبر واتساب")
                            .font(.subheadline.weight(.black))
                            .foregroundStyle(platform == .x ? RadarTheme.obsidian : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(platform == .x ? RadarTheme.volt : Color(hex: "#16A34A"))
                            .clipShape(ChamferedShape(cut: 8))
                    }

                    Button {
                        UIPasteboard.general.string = shareText
                        viewModel.incrementShareCount(for: article)
                        viewModel.showToast("تم نسخ نص المشاركة بنجاح!")
                        dismiss()
                    } label: {
                        Label("نسخ", systemImage: "doc.on.doc")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(RadarTheme.panel)
                            .overlay(Rectangle().stroke(RadarTheme.borderDark, lineWidth: 1))
                    }
                }

                Spacer()
            }
            .padding(16)
            .background(RadarTheme.carbon.ignoresSafeArea())
            .navigationTitle("استوديو النشر الفوري")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear {
                shareText = article.buildShareText(platform: platform)
            }
        }
    }

    private func launchPlatformShare() {
        let encoded = shareText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let targetURLString: String
        switch platform {
        case .x:
            targetURLString = "https://twitter.com/intent/tweet?text=\(encoded)"
        case .whatsapp:
            targetURLString = "https://wa.me/?text=\(encoded)"
        }
        if let url = URL(string: targetURLString) {
            viewModel.incrementShareCount(for: article)
            openURL(url)
            dismiss()
        }
    }
}

// MARK: - Safari Wrapper

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        vc.preferredBarTintColor = UIColor(RadarTheme.obsidian)
        vc.preferredControlTintColor = UIColor(RadarTheme.volt)
        return vc
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
