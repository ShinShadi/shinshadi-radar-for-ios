import SwiftUI

@main
struct ShinShadiRadarApp: App {
    @State private var viewModel = RadarViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
                .tint(RadarTheme.volt)
                .onOpenURL { url in
                    viewModel.handleDeepLink(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        viewModel.consumePendingIntentRoute()
                        viewModel.refreshIfDue()
                    }
                }
                .task {
                    viewModel.consumePendingIntentRoute()
                    await viewModel.initialLoad()
                }
        }
    }
}
