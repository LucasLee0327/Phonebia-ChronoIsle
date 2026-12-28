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
                    Text("這次守住了")
                        .font(IsleTheme.eyebrow(11, weight: .bold))
                        .foregroundStyle(IsleTheme.islandMint)
                        .tracking(1.6)

                    Text("今天第 \(summary.todayBlockedCount) 次守住自己")
                        .font(IsleTheme.display(24, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                        .multilineTextAlignment(.center)

                    Text("花了 \(summary.exposureSeconds) 秒，沒有掉進 \(summary.app.name)。")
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
                    Text("真的有急事：申請緊急通行（至少等 30 秒）")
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
