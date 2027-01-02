import SwiftUI

/// 開箱揭曉：禮盒先晃一下，再換成真正的建築。
public struct IsleUnboxRevealView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false
    @State private var raySpin = false
    private let instance: IsleBuildingInstance
    private let isNewDiscovery: Bool
    private let completesSeries: Bool

    public init(instance: IsleBuildingInstance, isNewDiscovery: Bool, completesSeries: Bool = false) {
        self.instance = instance
        self.isNewDiscovery = isNewDiscovery
        self.completesSeries = completesSeries
    }

    public var body: some View {
        let def = instance.definition
        VStack(spacing: 18) {
            Spacer(minLength: 8)
            Text(isNewDiscovery ? "NEW DISCOVERY · 圖鑑新收錄" : "WELCOME BACK · 再次落成")
                .font(IsleTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(def.rarity.color)
                .tracking(1.6)

            ZStack {
                IsleSunburst()
                    .fill(
                        RadialGradient(
                            colors: [def.rarity.color.opacity(0.55), def.rarity.color.opacity(0)],
                            center: .center, startRadius: 10, endRadius: 150
                        )
                    )
                    .frame(width: 300, height: 300)
                    .rotationEffect(.degrees(raySpin ? 360 : 0))
                    .opacity(isRevealed ? 1 : 0)

                IsleMiniatureView(instance: giftStandIn, time: .day, large: true)
                    .frame(width: 190, height: 240)
                    .scaleEffect(isRevealed ? 1.5 : 1)
                    .opacity(isRevealed ? 0 : 1)

                IsleMiniatureView(instance: instance, time: .day, large: true)
                    .frame(width: 230, height: 290)
                    .scaleEffect(isRevealed ? 1 : 0.3)
                    .opacity(isRevealed ? 1 : 0)
            }
            .frame(height: 290)

            VStack(spacing: 8) {
                IsleRarityBadge(rarity: def.rarity)
                Text(def.name)
                    .font(IsleTheme.display(26, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                    .multilineTextAlignment(.center)
                Text(def.subtitle)
                    .font(IsleTheme.body(14))
                    .foregroundStyle(IsleTheme.mistSecondary)
                    .multilineTextAlignment(.center)
                seriesLine
                Text(instance.isInWarehouse ? "島上沒有夠大的空地，先收進倉庫了" : "已在島上落成")
                    .font(IsleTheme.body(12, weight: .medium))
                    .foregroundStyle(IsleTheme.skyCyan)
            }
            .opacity(isRevealed ? 1 : 0)
            .padding(.horizontal, 24)

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Text("太棒了").frame(maxWidth: .infinity)
            }
            .buttonStyle(IsleActionButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            if reduceMotion {
                isRevealed = true
                return
            }
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { isRevealed = true }
            HapticAlarmEngine.shared.playSuccessPulse()
            withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) { raySpin = true }
        }
    }

    @ViewBuilder
    private var seriesLine: some View {
        let series = instance.definition.series
        if completesSeries {
            VStack(spacing: 4) {
                Label("「\(series.title)」全系列收齊！", systemImage: "checkmark.seal.fill")
                    .font(IsleTheme.display(15, weight: .bold))
                    .foregroundStyle(series.color)
                Text("送你一塊新板塊，回首頁點「擴建」就能選。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.foamIvory)
            }
            .padding(.vertical, 4)
        } else {
            IsleSeriesProgressLabel(series: series)
        }
    }

    private var giftStandIn: IsleBuildingInstance {
        IsleBuildingInstance(buildingKey: instance.buildingKey, gridX: 0, gridY: 0, isGiftBox: true)
    }
}

/// 開箱背景的放射光芒。
private struct IsleSunburst: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        for i in 0..<12 {
            let a = Double(i) / 12 * 2 * .pi
            let spread = 0.13
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + radius * cos(a - spread), y: center.y + radius * sin(a - spread)))
            path.addLine(to: CGPoint(x: center.x + radius * cos(a + spread), y: center.y + radius * sin(a + spread)))
            path.closeSubpath()
        }
        return path
    }
}

public struct IsleRarityBadge: View {
    let rarity: BuildingRarity

    public var body: some View {
        Text(rarity.label)
            .font(IsleTheme.eyebrow(11, weight: .bold))
            .foregroundStyle(rarity.color)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(rarity.color.opacity(0.16))
            .clipShape(Capsule())
    }
}

/// 「浮世花見 5/12」。
struct IsleSeriesProgressLabel: View {
    let series: IsleSeries

    var body: some View {
        let keys = PhonebiaStore.shared.state.isleWorld.discoveredKeys
        Label("\(series.title) \(series.discoveredCount(in: keys))/\(series.entries.count)", systemImage: series.symbolName)
            .font(IsleTheme.display(12, weight: .semibold))
            .foregroundStyle(series.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(series.color.opacity(0.16), in: Capsule())
    }
}

/// 圖鑑單棟介紹：大圖、日夜切換與解鎖方式。未解鎖時只有剪影。
public struct IsleBuildingDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var showsNight = false
    private let definition: IsleBuildingDefinition

    public init(definition: IsleBuildingDefinition) {
        self.definition = definition
    }

    public var body: some View {
        let unlocked = store.state.isleWorld.discoveredKeys.contains(definition.key)
        let owned = store.state.isleWorld.buildings.filter { $0.buildingKey == definition.key && !$0.isGiftBox }
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    ZStack(alignment: .bottomTrailing) {
                        IsleMiniatureView(definition: definition, time: showsNight ? .night : .day, silhouette: !unlocked, large: true)
                            .padding(22)
                            .frame(maxWidth: .infinity)
                            .frame(height: 270)
                            .background(IsleMiniatureBackdrop(night: showsNight))
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        if unlocked {
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                withAnimation(.easeInOut(duration: 0.25)) { showsNight.toggle() }
                            } label: {
                                Label(showsNight ? "看白天" : "看夜景", systemImage: showsNight ? "sun.max.fill" : "moon.stars.fill")
                                    .font(IsleTheme.display(12, weight: .semibold))
                                    .foregroundStyle(IsleTheme.foamIvory)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.black.opacity(0.45))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .padding(12)
                        }
                    }

                    VStack(spacing: 8) {
                        HStack(spacing: 6) {
                            IsleRarityBadge(rarity: definition.rarity)
                            IsleSeriesProgressLabel(series: definition.series)
                        }
                        Text(unlocked ? definition.name : "尚未發現")
                            .font(IsleTheme.display(24, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        if unlocked {
                            Text(definition.subtitle)
                                .font(IsleTheme.body(14))
                                .foregroundStyle(IsleTheme.mistSecondary)
                                .multilineTextAlignment(.center)
                        }
                    }

                    IsleCard {
                        VStack(alignment: .leading, spacing: 10) {
                            row("解鎖方式", definition.unlockHint, IsleTheme.skyCyan)
                            row("佔地", definition.footprint.title, IsleTheme.foamIvory)
                            if unlocked {
                                IsleRule()
                                row("目前擁有", "\(owned.count) 棟", IsleTheme.foamIvory)
                                if let first = owned.map(\.unlockedAt).min() {
                                    row("首次落成", first.formatted(date: .abbreviated, time: .omitted), IsleTheme.foamIvory)
                                }
                            }
                        }
                    }
                    if unlocked { orderCard }
                }
                .padding(20)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("建築檔案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }

    /// 喜歡同一種建築擺在一起的人，從這裡指定再蓋一棟。
    private var orderCard: some View {
        let orders = store.state.isleWorld.orders
        let mine = orders.filter { $0 == definition.key }.count
        let isFull = orders.count >= IsleDropEngine.maxOrders
        return IsleCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(mine > 0 ? "已排定加蓋 \(mine) 棟" : "再蓋一棟一樣的")
                    .font(IsleTheme.display(15, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Text("下次結算時優先送達，每棟用掉一箱，不影響保底。目前排了 \(orders.count)/\(IsleDropEngine.maxOrders) 棟。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.mistSecondary)
                HStack(spacing: 10) {
                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.orderBuilding(definition.key)
                    } label: {
                        Label("加蓋一棟", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(IsleActionButtonStyle())
                    .disabled(isFull)
                    .opacity(isFull ? 0.45 : 1)
                    if mine > 0 {
                        Button("取消一棟") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.cancelBuildingOrder(definition.key)
                        }
                        .buttonStyle(IsleSecondaryButtonStyle())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(IsleTheme.mistSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(color)
                .multilineTextAlignment(.trailing)
        }
        .font(IsleTheme.body(13, weight: .medium))
    }
}

/// 微縮圖後方的天空底色。
struct IsleMiniatureBackdrop: View {
    var night = false

    var body: some View {
        LinearGradient(
            colors: night
                ? [Color(red: 0.05, green: 0.08, blue: 0.20), Color(red: 0.14, green: 0.21, blue: 0.40)]
                : [Color(red: 0.36, green: 0.62, blue: 0.88), Color(red: 0.74, green: 0.90, blue: 0.94)],
            startPoint: .top, endPoint: .bottom
        )
    }
}
