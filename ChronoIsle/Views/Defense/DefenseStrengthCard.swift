import SwiftUI

struct DefenseStrengthCard: View {
    @State private var store = PhonebiaStore.shared

    var body: some View {
        let current = DefenseStrength.current(in: store.state)
        VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("STRENGTH", title: "要管多嚴？", trailing: current?.displayName ?? "自訂")

            HStack(spacing: 8) {
                ForEach(DefenseStrength.allCases) { strength in
                    let selected = current == strength
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        store.applyStrength(strength)
                    } label: {
                        Text(strength.displayName)
                            .font(IsleTheme.body(15, weight: .semibold))
                            .foregroundStyle(selected ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(selected ? IsleTheme.kodakGold : IsleTheme.celluloidSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text(current?.summary ?? "你調整過細項。點上面任一檔就會套用整組設定。")
                .font(IsleTheme.body(13))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Toggle("平常打開社群前，先問我要做什麼", isOn: Binding(
                get: { store.state.openHours.asksPurpose },
                set: { store.updateOpenHours(OpenHoursConfig(asksPurpose: $0, dailyLeisureMinutes: store.state.openHours.dailyLeisureMinutes)) }
            ))
            if store.state.openHours.asksPurpose {
                Stepper(value: Binding(
                    get: { store.state.openHours.dailyLeisureMinutes },
                    set: { store.updateOpenHours(OpenHoursConfig(asksPurpose: true, dailyLeisureMinutes: $0)) }
                ), in: 0...180, step: 5) {
                    Text("每天放鬆滑：\(store.state.openHours.dailyLeisureMinutes) 分鐘")
                }
            }
            Toggle("封鎖中不准把規則改鬆", isOn: Binding(
                get: { store.state.protectRulesWhileBlocked },
                set: { store.setProtectRulesWhileBlocked($0) }
            ))
            Text("防的是深夜衝動時的自己。開放時段可以自由調整。")
                .font(IsleTheme.body(12))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
        }
        .font(IsleTheme.body(14))
        .foregroundStyle(IsleTheme.ivoryInk)
        .tint(IsleTheme.kodakGold)
        .ruleGuardAlert()
    }
}

extension View {
    /// 規則保護擋下修改時，說清楚為什麼、以及該怎麼辦。
    func ruleGuardAlert(enabled: Bool = true) -> some View { modifier(RuleGuardAlert(enabled: enabled)) }
}

private struct RuleGuardAlert: ViewModifier {
    /// 上面疊著另一張也有提示框的頁面時，讓上層那張顯示
    let enabled: Bool
    @State private var store = PhonebiaStore.shared

    func body(content: Content) -> some View {
        content.alert("現在不能改鬆", isPresented: Binding(
            get: { enabled && store.guardNotice != nil },
            set: { if !$0 { store.guardNotice = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(store.guardNotice ?? "")
        }
    }
}
