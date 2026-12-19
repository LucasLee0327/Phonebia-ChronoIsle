import SwiftUI
import WidgetKit

@main
struct ChronoIsleWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ChronoIsleWidget()
        BuildLiveActivity()
        if #available(iOS 18.0, *) {
            StartBuildControlWidget()
        }
    }
}

@available(iOS 18.0, *)
struct StartBuildControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.phonebia.isle.control.build25") {
            ControlWidgetButton(action: StartBuildControlIntent()) {
                Label("開工 25m", systemImage: "hammer.fill")
            }
        }
        .displayName("Chrono Isle 開工")
        .description("一鍵開啟 25 分鐘建造專注計時與防線鎖定。")
    }
}
