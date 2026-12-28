import SwiftUI

public struct ScheduleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    private let existing: ScheduleRule?

    @State private var title: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var weekdays: Set<Int>
    @State private var appliesToAllApps: Bool
    @State private var assignedAppIDs: Set<UUID>
    @State private var isEnabled: Bool
    @State private var showLockedAlert = false

    public init(existing: ScheduleRule?) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "自訂禁用時段")
        _startDate = State(initialValue: Self.dateFromMinute(existing?.startMinute ?? 23 * 60))
        _endDate = State(initialValue: Self.dateFromMinute(existing?.endMinute ?? 7 * 60))
        _weekdays = State(initialValue: existing?.weekdays ?? Weekday.allDays)
        _appliesToAllApps = State(initialValue: existing?.appliesToAllApps ?? true)
        _assignedAppIDs = State(initialValue: existing?.assignedAppIDs ?? [])
        _isEnabled = State(initialValue: existing?.isEnabled ?? true)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("排程名稱") {
                    TextField("例如：深夜戒嚴、讀書專注", text: $title)
                }

                Section("禁用時間區間（支援跨午夜）") {
                    DatePicker("開始禁止", selection: $startDate, displayedComponents: .hourAndMinute)
                    DatePicker("結束禁止", selection: $endDate, displayedComponents: .hourAndMinute)

                    let preview = builtRulePreview()
                    HStack {
                        Text(preview.isOvernight ? "跨午夜區間" : "當日區間")
                            .font(IsleTheme.numeric(11, weight: .bold))
                            .foregroundStyle(IsleTheme.kodakGold)
                        Spacer()
                        Text(preview.formattedTimeRange)
                            .font(IsleTheme.numeric(12, weight: .semibold))
                            .foregroundStyle(IsleTheme.ivoryInk)
                    }
                }

                Section("重複星期") {
                    HStack(spacing: 8) {
                        ForEach(Weekday.displayOrder) { day in
                            let selected = weekdays.contains(day.rawValue)
                            Button {
                                if selected {
                                    weekdays.remove(day.rawValue)
                                } else {
                                    weekdays.insert(day.rawValue)
                                }
                            } label: {
                                Text(day.shortLabel)
                                    .font(IsleTheme.numeric(13, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selected ? IsleTheme.kodakGold : IsleTheme.elevatedReel)
                                    .foregroundStyle(selected ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack {
                        Button("每日") { weekdays = Weekday.allDays }
                        Spacer()
                        Button("平日") { weekdays = Weekday.weekdays }
                        Spacer()
                        Button("週末") { weekdays = Weekday.weekends }
                    }
                    .font(.caption)
                }

                Section("套用對象") {
                    Toggle("套用至所有受控 App", isOn: $appliesToAllApps)
                    if !appliesToAllApps {
                        ForEach(store.state.monitoredApps) { app in
                            Button {
                                if assignedAppIDs.contains(app.id) {
                                    assignedAppIDs.remove(app.id)
                                } else {
                                    assignedAppIDs.insert(app.id)
                                }
                            } label: {
                                HStack {
                                    Text(app.name)
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                    Spacer()
                                    if assignedAppIDs.contains(app.id) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(IsleTheme.kodakGold)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "新增禁用時段" : "編輯禁用時段")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let rule = builtRulePreview()
                        if existing != nil {
                            guard store.updateSchedule(rule) else {
                                showLockedAlert = true
                                return
                            }
                        } else {
                            store.addSchedule(rule)
                        }
                        dismiss()
                    }
                    .disabled(weekdays.isEmpty)
                }
            }
            .alert("這條排程鎖定中", isPresented: $showLockedAlert) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text("鎖定期間只能加嚴：可以延長時段、增加星期或 App，但不能縮短或移除。")
            }
        }
    }

    private func builtRulePreview() -> ScheduleRule {
        let cal = Calendar.current
        let sc = cal.dateComponents([.hour, .minute], from: startDate)
        let ec = cal.dateComponents([.hour, .minute], from: endDate)
        let startMin = (sc.hour ?? 23) * 60 + (sc.minute ?? 0)
        let endMin = (ec.hour ?? 7) * 60 + (ec.minute ?? 0)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        return ScheduleRule(
            id: existing?.id ?? UUID(),
            title: cleanTitle.isEmpty ? "自訂禁用時段" : cleanTitle,
            startMinute: startMin,
            endMinute: endMin,
            weekdays: weekdays,
            appliesToAllApps: appliesToAllApps,
            assignedAppIDs: assignedAppIDs,
            isEnabled: isEnabled,
            lockInUntil: existing?.lockInUntil
        )
    }

    private static func dateFromMinute(_ minute: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = minute / 60
        comps.minute = minute % 60
        return Calendar.current.date(from: comps) ?? Date()
    }
}
