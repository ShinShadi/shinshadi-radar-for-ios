import WidgetKit
import SwiftUI

@main
struct ShinShadiRadarWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RadarFeedWidget()
        RatingsRadarWidget()
        if #available(iOS 18.0, *) {
            OpenRadarControl()
            RefreshRadarControl()
            BreakingRadarControl()
        }
    }
}
