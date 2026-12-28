import SwiftUI

public struct IsleAftermathView: View {
    public let summary: BreachAftermath

    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared

    public init(summary: BreachAftermath) {
        self.summary = summary
    }

    public var body: some View {
        ZStack {
            IsleTheme.deepOceanSlate.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(IsleTheme.islandMint.opacity(0.16))
                        .frame(width: 96, height: 96)
                    Circle()
                        .strokeBorder(IsleTheme.islandMint.opacity(0.5), lineWidth: 1.2)
                        .frame(width: 96, height: 96)
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(IsleTheme.islandMint)
                }

                VStack(spacing: 10) {
                    Text("ISLAND SECURED · 奇蹟島守住")
                        .font(IsleTheme.eyebrow(11, weight: .bold))
                        .foregroundStyle(IsleTheme.islandMint)
                        .tracking(1.6)

                    Text("第 \(summary.todayBlockedCount) 次守住島嶼主導權")
                        .font(IsleTheme.display(24, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                        .multilineTextAlignment(.center)

                    Text("已成功避開「\(summary.app.name)」（耗時 \(summary.exposureSeconds) 秒）。")
                        .font(IsleTheme.body(14))
                        .foregroundStyle(IsleTheme.mistSecondary)
                        .multilineTextAlignment(.center)

                    if let repaired = summary.repairedBuildingName {
                        Text("🛠️ 已免費重建「\(repaired)」")
                            .font(IsleTheme.display(13, weight: .bold))
                            .foregroundStyle(IsleTheme.dawnAmber)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(IsleTheme.dawnAmber.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    coordinator.clearAftermath()
                } label: {
                    Text("回到奇蹟島")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle())

                Button {
                    let app = summary.app
                    coordinator.clearAftermath()
                    router.routeToEmergencyPassFromBreach(forAppID: app.id, app: app)
                } label: {
                    Text("若確有急事，轉入高摩擦審核通道（強制 ≥30 秒）")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                        .underline()
                }
                .padding(.bottom, 12)
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}
