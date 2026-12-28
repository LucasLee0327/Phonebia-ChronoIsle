import Combine
import SwiftUI

/// 開放時段打開容易分心的 App 時出現：先說要做什麼，拿到剛好夠用的時間。
public struct PurposeGateView: View {
    public let app: MonitoredApp

    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var chosen: AccessPurpose?
    @State private var remainingWait = 0
    @State private var grantedPass: EmergencyPass?

    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init(app: MonitoredApp) {
        self.app = app
    }

    private var openedToday: Int {
        PurposeGate.todayGrants(in: store.state).filter { $0.appID == app.id && $0.minutes > 0 }.count
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("打開 \(app.name) 要做什麼？")
                        .font(IsleTheme.display(26, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text(openedToday == 0 ? "這是今天第一次。" : "今天已經打開 \(openedToday) 次了。")
                        .font(IsleTheme.body(14))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
                .padding(.top, 24)

                ForEach(AccessPurpose.choices) { purpose in
                    purposeRow(purpose)
                }

                if let pass = grantedPass, app.launchURL == nil {
                    Text("已經開放到 \(pass.expiresAt.formatted(date: .omitted, time: .shortened))，請自己切回 \(app.name)。")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(IsleTheme.islandMint)
                } else if let chosen {
                    Button {
                        go(chosen)
                    } label: {
                        Text(remainingWait > 0 ? "想一下，\(remainingWait) 秒後可以前往" : "前往 \(app.name)")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(IsleSecondaryButtonStyle())
                    .disabled(remainingWait > 0)
                }

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    if grantedPass == nil { store.recordPurposeDeclined(for: app) }
                    router.purposeGateApp = nil
                } label: {
                    Text(grantedPass == nil ? "其實不用，放下手機" : "關閉")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle(fill: IsleTheme.islandMint, foreground: IsleTheme.deepOceanSlate))
            }
            .padding(20)
        }
        .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onReceive(ticker) { _ in
            if remainingWait > 0 { remainingWait -= 1 }
        }
    }

    private func purposeRow(_ purpose: AccessPurpose) -> some View {
        let minutes = PurposeGate.minutes(for: purpose, in: store.state)
        let selected = chosen == purpose
        return Button {
            HapticAlarmEngine.shared.playHardwareClick()
            guard chosen != purpose else { return }
            chosen = purpose
            remainingWait = PurposeGate.waitSeconds(for: purpose, in: store.state)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: purpose.symbolName)
                    .font(.title3)
                    .foregroundStyle(selected ? IsleTheme.dawnAmber : IsleTheme.foamIvory)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(purpose.displayName)
                        .font(IsleTheme.display(16, weight: .semibold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    if purpose == .leisure {
                        Text(minutes == nil
                             ? "今天的放鬆額度用完了，明天再來"
                             : "今天還能放鬆 \(PurposeGate.remainingLeisureMinutes(in: store.state)) 分鐘")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                }
                Spacer()
                if let minutes {
                    Text("\(minutes) 分鐘")
                        .font(IsleTheme.numeric(14, weight: .bold))
                        .foregroundStyle(selected ? IsleTheme.dawnAmber : IsleTheme.mistSecondary)
                }
            }
            .padding(14)
            .background(IsleTheme.islandSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? IsleTheme.dawnAmber : IsleTheme.hairline, lineWidth: selected ? 1.6 : 0.8)
            )
            .opacity(minutes == nil ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .disabled(minutes == nil || grantedPass != nil)
    }

    private func go(_ purpose: AccessPurpose) {
        guard let pass = store.grantPurpose(purpose, for: app) else {
            // 想的時候剛好進入封鎖時段
            router.routeToSilentEmergencyPass(forAppID: app.id)
            router.purposeGateApp = nil
            return
        }
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: false)
        grantedPass = pass
        chosen = nil
        if let url = app.launchURL {
            openURL(url)
            router.purposeGateApp = nil
        }
    }
}
