import ActivityKit
import SwiftUI
import WidgetKit

struct BuildLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BuildActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "hammer.fill")
                    .font(.title3)
                    .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))

                VStack(alignment: .leading, spacing: 2) {
                    Text("施工中 · \(context.attributes.title)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("鎖定 \(context.state.lockedAppCount) 個分心 App")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer()

                Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))
                    .frame(width: 68, alignment: .trailing)
            }
            .padding(14)
            .activityBackgroundTint(Color(red: 0.059, green: 0.125, blue: 0.196))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("施工中", systemImage: "hammer.fill")
                        .font(.caption.bold())
                        .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                        .font(.system(.caption, design: .monospaced).bold())
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.attributes.title) · 鎖定 \(context.state.lockedAppCount) 個 App")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
            } compactLeading: {
                Image(systemName: "hammer.fill")
                    .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))
            } compactTrailing: {
                Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .frame(width: 40)
            } minimal: {
                Image(systemName: "hammer.fill")
                    .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))
            }
        }
    }
}
