import WidgetKit
import SwiftUI
import AppIntents

// MARK: - 1. Control Center Button: Open ShinShadi Radar (Configurable Category)

@available(iOS 18.0, *)
struct CategoryControlValue {
    let category: RadarCategory
}

@available(iOS 18.0, *)
struct CategoryControlValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: RadarControlCategoryIntent) -> CategoryControlValue {
        CategoryControlValue(category: configuration.category)
    }

    func currentValue(configuration: RadarControlCategoryIntent) async throws -> CategoryControlValue {
        CategoryControlValue(category: configuration.category)
    }
}

@available(iOS 18.0, *)
struct OpenRadarControl: ControlWidget {
    static let kind = "com.shinshadi.radar.control.open"

    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: Self.kind,
            provider: CategoryControlValueProvider()
        ) { value in
            ControlWidgetButton(action: OpenRadarCategoryIntent(category: value.category)) {
                Label(
                    value.category == .all ? "ShinShadi Radar" : "رادار \(value.category.arabicLabel)",
                    systemImage: value.category.sfSymbol
                )
            }
        }
        .displayName("فتح ShinShadi Radar")
        .description("وصول فوري من مركز التحكم إلى ShinShadi Radar أو أي قسم تختاره (ألعاب، تقييمات، ترفيه، PC، سيارات).")
    }
}

// MARK: - 2. Control Center Button: Instant Background Sync

@available(iOS 18.0, *)
struct RefreshRadarControl: ControlWidget {
    static let kind = "com.shinshadi.radar.control.refresh"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: RefreshRadarIntent()) {
                Label("تحديث الرادار", systemImage: "arrow.triangle.2.circlepath")
            }
        }
        .displayName("تحديث ShinShadi Radar")
        .description("يحدّث جميع الأخبار والتقييمات والويدجت فوراً بضغطة واحدة من مركز التحكم.")
    }
}

// MARK: - 3. Control Center Button: Live Breaking Signals

@available(iOS 18.0, *)
struct BreakingCountValueProvider: ControlValueProvider {
    var previewValue: Int { 6 }

    func currentValue() async throws -> Int {
        let cached = RadarStore.shared.loadCachedResponse()
        let count = cached?.articles.filter { $0.isBreaking == true }.count ?? 0
        return count
    }
}

@available(iOS 18.0, *)
struct BreakingRadarControl: ControlWidget {
    static let kind = "com.shinshadi.radar.control.breaking"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: Self.kind,
            provider: BreakingCountValueProvider()
        ) { breakingCount in
            ControlWidgetButton(action: OpenBreakingNewsIntent()) {
                Label {
                    Text(breakingCount > 0 ? "عاجل (\(breakingCount))" : "عاجل الرادار")
                } icon: {
                    Image(systemName: "bolt.horizontal.circle.fill")
                }
            }
        }
        .displayName("عاجل ShinShadi Radar")
        .description("يفتح أحدث خبر عاجل في ShinShadi Radar مباشرة من مركز التحكم أو شاشة القفل.")
    }
}
