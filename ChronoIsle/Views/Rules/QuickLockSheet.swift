import SwiftUI

public struct QuickLockSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var selectedMinutes: Int = 60

    private let presets = [15, 30, 60, 120, 240]

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                CelluloidCard {
                    VStack(alignment: .leading, spacing: 10) {
                        EditorialSectionHeader("QUICK LOCK", title: "立即強制戒嚴")
                        Text("啟動後，所有受控 App 將立刻進入最高警戒狀態，直到時間結束為止。")
                            .font(.subheadline)
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 10)], spacing: 10) {
                    ForEach(presets, id: \.self) { mins in
                        let selected = selectedMinutes == mins
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            selectedMinutes = mins
                        } label: {
                            VStack(spacing: 4) {
                                Text("\(mins)")
                                    .font(IsleTheme.numeric(22, weight: .bold))
                                Text("分鐘")
                                    .font(IsleTheme.numeric(11))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(selected ? IsleTheme.kodakGold : IsleTheme.celluloidSurface)
                            .foregroundStyle(selected ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(selected ? IsleTheme.kodakGold.opacity(0.6) : IsleTheme.hairline, lineWidth: 1)
                            )
                        }
                    }
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    store.activateQuickLock(durationMinutes: selectedMinutes, appliesToAllApps: true)
                    dismiss()
                } label: {
                    Text("立即鎖定 \(selectedMinutes) 分鐘")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.kodakGold, foreground: IsleTheme.cinemaObsidian))
            }
            .padding(16)
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("即時專注鎖定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
