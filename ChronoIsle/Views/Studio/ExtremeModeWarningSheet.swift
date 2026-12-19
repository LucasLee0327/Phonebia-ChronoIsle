import SwiftUI

public struct ExtremeModeWarningSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var ackStartleRisk: Bool = false
    @State private var ackNoTraumaHistory: Bool = false

    public var onUnlocked: (() -> Void)?

    public init(onUnlocked: (() -> Void)? = nil) {
        self.onUnlocked = onUnlocked
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    CelluloidCard(borderColor: IsleTheme.safelightRed.opacity(0.65)) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.octagon.fill")
                                    .font(.title2)
                                    .foregroundStyle(IsleTheme.safelightRed)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("EXTREME MODULE · 高壓警戒確認")
                                        .font(IsleTheme.eyebrow(10, weight: .bold))
                                        .foregroundStyle(IsleTheme.safelightRed)
                                        .tracking(1.4)
                                    Text("極端高壓警報解鎖前風險告知")
                                        .font(IsleTheme.editorialSerif(18, weight: .bold))
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                }
                            }

                            Text("此模組包含強化暗房紅光視覺，以及「核廠雙音警笛／高頻急促蜂鳴」音效。\n\n如果你曾經對國家級警報、防空警報或突然巨響產生心悸、恐慌或創傷反應，強烈建議維持「安全預設 + 自錄吐槽語音」，效果已經足夠強且不易產生厭惡逃避。")
                                .font(IsleTheme.body(14))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                                .lineSpacing(4)
                        }
                    }

                    EditorialRule()

                    VStack(alignment: .leading, spacing: 14) {
                        EditorialSectionHeader("CONFIRM", title: "請逐項確認以下事項才能解鎖")

                        Toggle(isOn: $ackStartleRisk) {
                            Text("我了解此模式會使用高壓紅光與較尖銳的警報頻率，可能造成驚嚇或生理緊張。")
                                .font(IsleTheme.body(14))
                                .foregroundStyle(IsleTheme.ivoryInk)
                        }
                        .tint(IsleTheme.safelightRed)

                        EditorialRule()

                        Toggle(isOn: $ackNoTraumaHistory) {
                            Text("我確認目前身心狀況適合使用高強度警示，且不會在安靜／開車等危險場合誤用。")
                                .font(IsleTheme.body(14))
                                .foregroundStyle(IsleTheme.ivoryInk)
                        }
                        .tint(IsleTheme.safelightRed)
                    }

                    Button {
                        HapticAlarmEngine.shared.playWarningBump()
                        store.unlockExtremeMode()
                        onUnlocked?()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.open.trianglebadge.exclamationmark.fill")
                            Text("我已確認風險，解鎖極端警報模組")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(
                        fill: (ackStartleRisk && ackNoTraumaHistory) ? IsleTheme.safelightRed : IsleTheme.celluloidSurface,
                        foreground: (ackStartleRisk && ackNoTraumaHistory) ? .white : IsleTheme.silverHalideSecondary
                    ))
                    .disabled(!(ackStartleRisk && ackNoTraumaHistory))

                    Button("保持安全預設，取消返回") {
                        dismiss()
                    }
                    .font(IsleTheme.body(13, weight: .medium))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                }
                .padding(20)
            }
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("極端模式安全鎖")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
}
