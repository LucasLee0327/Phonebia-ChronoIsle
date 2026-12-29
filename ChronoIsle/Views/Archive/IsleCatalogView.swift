import SwiftUI

public struct IsleCatalogView: View {
    public enum Filter: String, CaseIterable, Identifiable {
        case all = "全部"
        case regular = "日常池"
        case easterEgg = "條件彩蛋"
        public var id: String { rawValue }
    }

    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var filter: Filter = .all
    @State private var selectedRarity: BuildingRarity?
    @State private var detailTarget: IsleBuildingDefinition?
    @State private var reveal: IsleUnboxReveal?
    @State private var warehouseMessage: String?

    public init() {}

    private var filteredCatalog: [IsleBuildingDefinition] {
        IsleBuildingCatalog.allEntries.filter { def in
            switch filter {
            case .all: break
            case .regular: if def.isConditionalEasterEgg { return false }
            case .easterEgg: if !def.isConditionalEasterEgg { return false }
            }
            if let rar = selectedRarity, def.rarity != rar { return false }
            return true
        }
    }

    private var shouldShowYearInReviewBanner: Bool {
        Calendar.current.component(.month, from: Date()) == 12
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    summaryCard
                    if shouldShowYearInReviewBanner {
                        yearInReviewBanner
                    }
                    if !store.state.isleWorld.unopenedGifts.isEmpty {
                        unopenedGiftDock
                    }
                    if !store.state.isleWorld.ruinedBuildings.isEmpty {
                        ruinsRepairStrip
                    }
                    if !store.state.isleWorld.warehouseBuildings.filter({ !$0.isGiftBox }).isEmpty {
                        warehouseDock
                    }
                    rarityOddsStrip
                    filterControls
                    catalogGrid
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .isleScrollEdgeSafe()
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .sheet(item: $detailTarget) { IsleBuildingDetailSheet(definition: $0) }
            .sheet(item: $reveal) { IsleUnboxRevealView(instance: $0.instance, isNewDiscovery: $0.isNewDiscovery) }
            .navigationTitle("建築圖鑑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        router.presentPostcardShare = true
                    } label: {
                        Image(systemName: "photo.on.rectangle.angled")
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    .accessibilityLabel("島嶼夜景明信片")

                    Button {
                        router.presentYearInReview = true
                    } label: {
                        Image(systemName: "sparkles")
                            .foregroundStyle(IsleTheme.dawnAmber)
                    }
                    .accessibilityLabel("年度島嶼回顧")
                }
            }
        }
    }

    private var summaryCard: some View {
        let world = store.state.isleWorld
        let discovered = world.discoveredKeys.count
        let total = IsleBuildingCatalog.allEntries.count
        return IsleCard {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ISLE ATLAS")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.skyCyan)
                    Text("已解鎖 \(discovered) / \(total) 座奇蹟")
                        .font(IsleTheme.display(20, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text("保底計數 \(world.pityCounter)/\(IsleDropEngine.pityGuaranteeThreshold) · 累計重建 \(world.totalRuinsRepaired) 棟")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
                Spacer()
                CircularProgressRing(progress: Double(discovered) / Double(max(1, total)))
                    .frame(width: 54, height: 54)
            }
        }
    }

    private var yearInReviewBanner: some View {
        Button {
            HapticAlarmEngine.shared.playHardwareClick()
            router.presentYearInReview = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "crown.fill")
                    .font(.title2)
                    .foregroundStyle(IsleTheme.deepOceanSlate)
                VStack(alignment: .leading, spacing: 2) {
                    Text("年度奇蹟島回顧已開放")
                        .font(IsleTheme.display(15, weight: .bold))
                        .foregroundStyle(IsleTheme.deepOceanSlate)
                    Text("看看今年解鎖了幾座建築與擊退紀錄 →")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.deepOceanSlate.opacity(0.82))
                }
                Spacer()
            }
            .padding(14)
            .background(
                LinearGradient(
                    colors: [IsleTheme.cautionYellow, IsleTheme.dawnAmber],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var unopenedGiftDock: some View {
        VStack(alignment: .leading, spacing: 8) {
            IsleSectionHeader("UNOPENED GIFTS", title: "待拆專注禮盒", trailing: "\(store.state.isleWorld.unopenedGifts.count) 箱")
            ForEach(store.state.isleWorld.unopenedGifts) { gift in
                HStack(spacing: 12) {
                    IsleMiniatureView(instance: gift)
                        .frame(width: 40, height: 50)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(gift.earnedReason)
                            .font(IsleTheme.display(14, weight: .semibold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Text(gift.isInWarehouse ? "存放於倉庫" : "位在\(store.state.isleWorld.placeName(gift.tile))")
                            .font(IsleTheme.body(11))
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                    Spacer()
                    Button("開箱") {
                        HapticAlarmEngine.shared.playHardwareClick()
                        reveal = store.unboxForReveal(id: gift.id)
                    }
                    .font(IsleTheme.display(13, weight: .bold))
                    .foregroundStyle(IsleTheme.deepOceanSlate)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(IsleTheme.dawnAmber)
                    .clipShape(Capsule())
                }
                .padding(12)
                .background(IsleTheme.islandSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(IsleTheme.dawnAmber.opacity(0.45), lineWidth: 0.8))
            }
        }
    }

    private var ruinsRepairStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            IsleSectionHeader("RUINS", title: "待重建冒煙廢墟", trailing: "\(store.state.isleWorld.ruinedBuildings.count) 棟")
            ForEach(store.state.isleWorld.ruinedBuildings) { ruin in
                HStack(spacing: 12) {
                    IsleMiniatureView(instance: ruin)
                        .frame(width: 44, height: 54)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ruin.definition.name)
                            .font(IsleTheme.display(14, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Text("\(ruin.isInWarehouse ? "存放於倉庫" : store.state.isleWorld.placeName(ruin.tile)) · 可免費重建")
                            .font(IsleTheme.body(11))
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                    Spacer()
                    Button("重建") {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        _ = store.repairBuilding(id: ruin.id)
                    }
                    .font(IsleTheme.display(12, weight: .bold))
                    .foregroundStyle(IsleTheme.deepOceanSlate)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(IsleTheme.islandMint)
                    .clipShape(Capsule())
                }
                .padding(12)
                .background(IsleTheme.breakingRed.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var warehouseDock: some View {
        let world = store.state.isleWorld
        let stored = world.warehouseBuildings.filter { !$0.isGiftBox }
        let isFull = IsleDropEngine.nextEmptyTile(in: world) == nil
        return VStack(alignment: .leading, spacing: 8) {
            IsleSectionHeader("WAREHOUSE", title: "倉庫裡的建築", trailing: "\(stored.count) 棟")
            if isFull {
                Text("島上 \(world.capacity) 格已滿。到「今日島嶼」點「擺設」就能換這些上場，或「擴建」接一座新島。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.mistSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(stored) { item in
                        VStack(spacing: 6) {
                            IsleMiniatureView(instance: item)
                                .frame(width: 74, height: 92)
                            Text(item.definition.name)
                                .font(IsleTheme.display(12, weight: .semibold))
                                .foregroundStyle(IsleTheme.foamIvory)
                                .lineLimit(1)
                            Button("擺上島") {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                if store.placeFromWarehouse(id: item.id) {
                                    warehouseMessage = "\(item.definition.name) 已擺上空島"
                                }
                            }
                            .font(IsleTheme.display(12, weight: .bold))
                            .foregroundStyle(isFull ? IsleTheme.mistSecondary : IsleTheme.deepOceanSlate)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isFull ? IsleTheme.elevatedDeck : IsleTheme.islandMint)
                            .clipShape(Capsule())
                            .disabled(isFull)
                        }
                        .padding(10)
                        .frame(width: 122)
                        .background(IsleTheme.islandSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            if let warehouseMessage {
                Text(warehouseMessage)
                    .font(IsleTheme.body(12, weight: .medium))
                    .foregroundStyle(IsleTheme.islandMint)
            }
        }
    }

    private var rarityOddsStrip: some View {
        let odds = IsleDropEngine.rarityOdds(
            focusMinutes: RuleEngine.todayFocusMinutes(in: store.state),
            streakDays: RuleEngine.currentStreakDays(in: store.state),
            pityCounter: IsleDropEngine.effectivePityCounter(in: store.state.isleWorld)
        )
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("下一箱稀有度即時試算")
                    .font(IsleTheme.body(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.mistSecondary)
                Spacer()
                if odds.pityActive {
                    Text("保底啟動：必出 ED.IV")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.cautionYellow)
                }
            }
            HStack(spacing: 6) {
                oddsPill("ED.I", odds.ed1Percent, BuildingRarity.ed1Common.color)
                oddsPill("ED.II", odds.ed2Percent, BuildingRarity.ed2Craft.color)
                oddsPill("ED.III", odds.ed3Percent, BuildingRarity.ed3Landmark.color)
                oddsPill("ED.IV", odds.ed4Percent, BuildingRarity.ed4Wonder.color)
            }
        }
    }

    private func oddsPill(_ code: String, _ pct: Int, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(code).font(IsleTheme.eyebrow(10, weight: .bold)).foregroundStyle(color)
            Text("\(pct)%").font(IsleTheme.numeric(12, weight: .bold)).foregroundStyle(IsleTheme.foamIvory)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(color.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    private var filterControls: some View {
        VStack(spacing: 8) {
            IsleUnderlineTabs(items: Filter.allCases, selection: $filter)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    rarityFilterButton(nil, title: "全稀有度")
                    ForEach(BuildingRarity.allCases) { r in
                        rarityFilterButton(r, title: "\(r.code) \(r.label)")
                    }
                }
            }
        }
    }

    private func rarityFilterButton(_ rar: BuildingRarity?, title: String) -> some View {
        let active = selectedRarity == rar
        return Button(title) {
            HapticAlarmEngine.shared.playHardwareClick()
            selectedRarity = rar
        }
        .font(IsleTheme.display(12, weight: .semibold))
        .foregroundStyle(active ? IsleTheme.deepOceanSlate : IsleTheme.foamIvory)
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(active ? (rar?.color ?? IsleTheme.dawnAmber) : IsleTheme.islandSurface)
        .clipShape(Capsule())
    }

    private var catalogGrid: some View {
        let discovered = store.state.isleWorld.discoveredKeys
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: cols, spacing: 10) {
            ForEach(filteredCatalog) { def in
                let isUnlocked = discovered.contains(def.key)
                let isRuined = store.state.isleWorld.buildings.contains { $0.buildingKey == def.key && $0.isRuined }
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    detailTarget = def
                } label: {
                    catalogCard(def, isUnlocked: isUnlocked, isRuined: isRuined)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isUnlocked ? "\(def.name)，\(def.rarity.label)" : "未解鎖建築，\(def.unlockHint)")
            }
        }
    }

    private func catalogCard(_ def: IsleBuildingDefinition, isUnlocked: Bool, isRuined: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            IsleMiniatureView(definition: def, silhouette: !isUnlocked, ruined: isRuined)
                .padding(.top, 4)
                .frame(maxWidth: .infinity)
                .frame(height: 128)
                .background(
                    IsleMiniatureBackdrop()
                        .opacity(isUnlocked ? 1 : 0.28)
                )
                .overlay(alignment: .topTrailing) {
                    Text(def.rarity.code)
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(isUnlocked ? def.rarity.color : IsleTheme.mistSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(IsleTheme.deepOceanSlate.opacity(0.82))
                        .clipShape(Capsule())
                        .padding(8)
                }
                .overlay(alignment: .topLeading) {
                    if isRuined || !isUnlocked {
                        Image(systemName: isRuined ? "flame.fill" : "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(isRuined ? IsleTheme.cautionYellow : IsleTheme.mistSecondary)
                            .padding(6)
                            .background(IsleTheme.deepOceanSlate.opacity(0.82))
                            .clipShape(Circle())
                            .padding(8)
                    }
                }
                .clipped()
            VStack(alignment: .leading, spacing: 3) {
                Text(isUnlocked ? def.name : "？？？")
                    .font(IsleTheme.display(15, weight: .bold))
                    .foregroundStyle(isUnlocked ? IsleTheme.foamIvory : IsleTheme.mistSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(isUnlocked ? def.subtitle : def.unlockHint)
                    .font(IsleTheme.body(11))
                    .foregroundStyle(IsleTheme.mistSecondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(isRuined ? IsleTheme.breakingRed.opacity(0.16) : IsleTheme.islandSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isUnlocked ? def.rarity.color.opacity(0.38) : IsleTheme.hairline, lineWidth: 0.7)
        )
    }
}

private struct CircularProgressRing: View {
    let progress: Double
    var body: some View {
        ZStack {
            Circle().stroke(IsleTheme.elevatedDeck, lineWidth: 6)
            Circle()
                .trim(from: 0, to: min(1.0, max(0.0, progress)))
                .stroke(IsleTheme.dawnAmber, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(round(progress * 100)))%")
                .font(IsleTheme.numeric(11, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
        }
    }
}
