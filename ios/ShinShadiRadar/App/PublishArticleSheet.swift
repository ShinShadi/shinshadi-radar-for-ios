import SwiftUI

struct PublishArticleSheet: View {
    let viewModel: RadarViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var category: RadarCategory = .gaming
    @State private var scoreText: String = ""
    @State private var isBreaking: Bool = false
    @State private var title: String = ""
    @State private var excerpt: String = ""
    @State private var bodyText: String = ""
    @State private var tagsText: String = ""

    private let publishableCategories: [RadarCategory] = [.gaming, .reviews, .entertainment, .pc, .cars]

    var body: some View {
        NavigationStack {
            Form {
                Section("التصنيف والتقييم") {
                    Picker("القسم الرئيسي", selection: $category) {
                        ForEach(publishableCategories) { cat in
                            Text(cat.arabicLabel).tag(cat)
                        }
                    }
                    TextField("التقييم (اختياري — مثال: 92)", text: $scoreText)
                        .keyboardType(.decimalPad)
                    Toggle("خبر عاجل (يظهر في شريط الرادار)", isOn: $isBreaking)
                        .tint(RadarTheme.crimson)
                }

                Section("محتوى الخبر") {
                    TextField("عنوان الخبر", text: $title)
                    TextField("ملخص سريع للبطاقة والمشاركة", text: $excerpt, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("تفاصيل الخبر الكاملة", text: $bodyText, axis: .vertical)
                        .lineLimit(4...8)
                    TextField("الوسوم (مفصولة بفاصلة)", text: $tagsText)
                }
            }
            .navigationTitle("نشر خبر في الرادار")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("نشر") {
                        let score = Double(scoreText.trimmingCharacters(in: .whitespaces))
                        viewModel.publishLocalArticle(
                            category: category,
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            excerpt: excerpt.trimmingCharacters(in: .whitespacesAndNewlines),
                            bodyText: bodyText.trimmingCharacters(in: .whitespacesAndNewlines),
                            score: score,
                            tagsText: tagsText,
                            isBreaking: isBreaking
                        )
                        dismiss()
                    }
                    .fontWeight(.black)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || excerpt.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
