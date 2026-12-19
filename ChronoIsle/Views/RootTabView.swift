import Combine
import SwiftUI

public struct RootTabView: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var now = Date()

    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            activeSystemBanner

            TabView(selection: $router.selectedTab) {
                ChronoIsleHomeView()
                    .tag(RootTab.island)
                    .tabItem {
                        Label(RootTab.island.title, systemImage: RootTab.island.symbolName)
                    }

                DefenseStudioView()
                    .tag(RootTab.defense)
                    .tabItem {
                        Label(RootTab.defense.title, systemImage: RootTab.defense.symbolName)
                    }

                IsleCatalogView()
                    .tag(RootTab.catalog)
                    .tabItem {
                        Label(RootTab.catalog.title, systemImage: RootTab.catalog.symbolName)
                    }

                PersonalProfileInsightsView()
                    .tag(RootTab.profile)
                    .tabItem {
                        Label(RootTab.profile.title, systemImage: RootTab.profile.symbolName)
                    }
            }
        }
        .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
        .onReceive(ticker) { tick in
            now = tick
            store.pruneExpiredSessions(now: tick, saveIfChanged: true)
        }
    }

    @ViewBuilder
    private var activeSystemBanner: some View {
        if let focus = store.state.activeFocusSession, focus.targetEndAt > now {
            HStack(spacing: 10) {
                StatusLED(color: IsleTheme.dawnAmber, pulsing: true, size: 7)
                Text("施工中 · \(focus.title)")
                    .font(IsleTheme.display(13, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                    .lineLimit(1)
                Spacer()
                Text(formatRemaining(focus.remainingSeconds(at: now)))
                    .font(IsleTheme.numeric(13, weight: .bold))
                    .foregroundStyle(IsleTheme.dawnAmber)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(IsleTheme.islandSurface)
            .overlay(alignment: .bottom) { IsleRule(opacity: 0.22) }
        } else if let ql = store.state.quickLock, ql.endsAt > now {
            HStack(spacing: 10) {
                StatusLED(color: IsleTheme.deepOceanSlate, pulsing: true, size: 7)
                Text("QUICK LOCK · 全島專注鎖定中")
                    .font(IsleTheme.display(12, weight: .bold))
                    .foregroundStyle(IsleTheme.deepOceanSlate)
                Spacer()
                Text(formatRemaining(ql.remainingSeconds(at: now)))
                    .font(IsleTheme.numeric(13, weight: .bold))
                    .foregroundStyle(IsleTheme.deepOceanSlate)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(IsleTheme.dawnAmber)
        } else if let firstPass = store.state.activePasses.first(where: { $0.isActive(at: now) }) {
            HStack(spacing: 10) {
                StatusLED(color: IsleTheme.islandMint, pulsing: true, size: 7)
                Text("無聲通行證 · \(firstPass.appName)")
                    .font(IsleTheme.body(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Spacer()
                Text("剩餘 \(formatRemaining(firstPass.remainingSeconds(at: now)))")
                    .font(IsleTheme.numeric(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.islandMint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(IsleTheme.elevatedDeck)
        } else if store.isMeetingSilentActive(at: now) {
            HStack(spacing: 10) {
                StatusLED(color: IsleTheme.islandMint, pulsing: false, size: 7)
                Text("會議靜音 · 僅強震動")
                    .font(IsleTheme.body(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Spacer()
                Text(formatRemaining(store.meetingSilentRemainingSeconds(at: now)))
                    .font(IsleTheme.numeric(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.islandMint)
                Button("結束") {
                    HapticAlarmEngine.shared.playHardwareClick()
                    store.setMeetingSilentMode(minutes: nil, now: now)
                }
                .font(IsleTheme.body(11, weight: .bold))
                .foregroundStyle(IsleTheme.deepOceanSlate)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(IsleTheme.islandMint)
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(IsleTheme.elevatedDeck)
        }
    }

    private func formatRemaining(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
