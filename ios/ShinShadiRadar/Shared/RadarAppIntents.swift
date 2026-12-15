import Foundation
import AppIntents
import WidgetKit

// MARK: - 1. Home Screen Widget Configuration Intent

public struct RadarCategoryWidgetIntent: WidgetConfigurationIntent {
    public static var title: LocalizedStringResource = "تخصيص قسم الرادار"
    public static var description = IntentDescription("اختر قسم الأخبار أو التقييمات المعروض في الويدجت.")

    @Parameter(title: "القسم", default: .all)
    public var category: RadarCategory

    public init() {
        self.category = .all
    }

    public init(category: RadarCategory) {
        self.category = category
    }
}

// MARK: - 2. Control Center Configuration Intent (iOS 18+)

@available(iOS 18.0, *)
public struct RadarControlCategoryIntent: ControlConfigurationIntent {
    public static var title: LocalizedStringResource = "قسم زر مركز التحكم"
    public static var description = IntentDescription("اختر القسم الذي يُفتح عند الضغط على زر ShinShadi Radar في مركز التحكم.")

    @Parameter(title: "القسم", default: .all)
    public var category: RadarCategory

    public init() {
        self.category = .all
    }

    public init(category: RadarCategory) {
        self.category = category
    }
}

// MARK: - 3. Open Radar Category Intent (Used by Control Center & Shortcuts)

public struct OpenRadarCategoryIntent: AppIntent {
    public static var title: LocalizedStringResource = "فتح قسم في ShinShadi Radar"
    public static var description = IntentDescription("يفتح تطبيق ShinShadi Radar مباشرة على القسم المحدد.")
    public static var openAppWhenRun: Bool { true }

    @Parameter(title: "القسم", default: .all)
    public var category: RadarCategory

    public init() {
        self.category = .all
    }

    public init(category: RadarCategory) {
        self.category = category
    }

    public func perform() async throws -> some IntentResult {
        RadarStore.shared.setPendingRoute(
            RadarPendingRoute(kind: .category, value: category.rawValue)
        )
        return .result()
    }
}

// MARK: - 4. Open Latest Breaking News Intent (Control Center & Siri)

public struct OpenBreakingNewsIntent: AppIntent {
    public static var title: LocalizedStringResource = "فتح آخر خبر عاجل"
    public static var description = IntentDescription("يفتح تطبيق ShinShadi Radar مباشرة على أحدث خبر عاجل في الرادار.")
    public static var openAppWhenRun: Bool { true }

    public init() {}

    public func perform() async throws -> some IntentResult {
        RadarStore.shared.setPendingRoute(
            RadarPendingRoute(kind: .breaking)
        )
        return .result()
    }
}

// MARK: - 5. Silent Live Refresh Intent (Interactive Widget + Control Center Button)

public struct RefreshRadarIntent: AppIntent {
    public static var title: LocalizedStringResource = "تحديث رادار الأخبار"
    public static var description = IntentDescription("يجلب أحدث الأخبار والتقييمات فوراً من ShinShadi Radar ويحدّث جميع الويدجت.")
    public static var openAppWhenRun: Bool { false }

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let response = await RadarAPIClient.shared.fetchOrCached(forceFresh: true)
        RadarStore.shared.reloadSystemExtensions()
        let count = response.articles.count
        return .result(dialog: "تم تحديث ShinShadi Radar — \(count) إشارة نشطة.")
    }
}

// MARK: - 6. Siri & Apple Shortcuts Registration

public struct RadarShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenRadarCategoryIntent(),
            phrases: [
                "افتح \(.applicationName)",
                "شغّل رادار \(.applicationName)",
                "Open \(.applicationName)"
            ],
            shortTitle: "فتح الرادار",
            systemImageName: "dot.radiowaves.left.and.right"
        )
        AppShortcut(
            intent: OpenBreakingNewsIntent(),
            phrases: [
                "أخبار العاجل في \(.applicationName)",
                "آخر عاجل في \(.applicationName)",
                "Breaking news in \(.applicationName)"
            ],
            shortTitle: "آخر خبر عاجل",
            systemImageName: "bolt.horizontal.circle.fill"
        )
        AppShortcut(
            intent: RefreshRadarIntent(),
            phrases: [
                "حدّث \(.applicationName)",
                "تحديث أخبار \(.applicationName)",
                "Refresh \(.applicationName)"
            ],
            shortTitle: "تحديث الرادار",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }
}
