import SwiftUI
import WidgetKit

struct ChronoIsleEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSharedSnapshot
}

struct ChronoIsleTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> ChronoIsleEntry {
        ChronoIsleEntry(date: Date(), snapshot: WidgetSharedSnapshot(todayFocusMinutes: 45, todaySoberPercent: 98, islandBuildingCount: 8))
    }

    func getSnapshot(in context: Context, completion: @escaping (ChronoIsleEntry) -> Void) {
        completion(ChronoIsleEntry(date: Date(), snapshot: WidgetSharedSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ChronoIsleEntry>) -> Void) {
        let now = Date()
        let entry = ChronoIsleEntry(date: now, snapshot: WidgetSharedSnapshot.load())
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: now) ?? now.addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct ChronoIsleWidget: Widget {
    let kind: String = "com.phonebia.isle.widget.status"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ChronoIsleTimelineProvider()) { entry in
            ChronoIsleWidgetView(entry: entry)
                .containerBackground(Color(red: 0.059, green: 0.125, blue: 0.196), for: .widget)
        }
        .configurationDisplayName("微縮奇蹟島")
        .description("即時顯示今日清醒比例、開工分鐘、建築數量與待修廢墟。")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular])
    }
}

struct ChronoIsleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ChronoIsleEntry

    var body: some View {
        let s = entry.snapshot
        switch family {
        case .accessoryCircular:
            VStack(spacing: 1) {
                Image(systemName: s.islandRuinedCount > 0 ? "flame.fill" : "building.2.fill")
                    .font(.caption)
                Text("\(s.islandBuildingCount)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
        case .accessoryInline:
            Text("奇蹟島 \(s.islandBuildingCount) 棟 · 清醒 \(s.todaySoberPercent)%")
        default:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("CHRONO ISLE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                    Spacer()
                    if s.islandRuinedCount > 0 {
                        Text("廢墟 \(s.islandRuinedCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(red: 0.98, green: 0.80, blue: 0.08))
                    } else if s.islandGiftCount > 0 {
                        Text("🎁 \(s.islandGiftCount)")
                            .font(.system(size: 10, weight: .bold))
                    }
                }

                Spacer()

                Text("\(s.islandBuildingCount) 棟建築")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                HStack(spacing: 12) {
                    Text("清醒 \(s.todaySoberPercent)%")
                        .foregroundStyle(Color(red: 0.45, green: 0.78, blue: 0.62))
                    Text("開工 \(s.todayFocusMinutes)m")
                        .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.04))
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .padding(2)
        }
    }
}
