import SwiftUI

public struct IsleCatalogView: View {
    /// 預設照系列一排一排看；選了稀有度或彩蛋就攤平成一整頁。
    enum Filter: Hashable {
        case series, rarity(BuildingRarity), easterEgg
    }

    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var filter: Filter = .series
    @State private var reveal: IsleUnboxReveal?
    @State private var warehouseMessage: String?

    public init() {}

    private var filteredCatalog: [IsleBuildingDefinition] {
        switch filter {
        case .series: return []
        case .rarity(let rarity): return IsleBuildingCatalog.allEntries.filter { $0.rarity == rarity }
        case .easterEgg: return IsleBuildingCatalog.allEntries.filter(\.isConditionalEasterEgg)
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
                    if filter == .series {
                        LazyVStack(alignment: .leading, spacing: 26) {
                            ForEach(IsleSeries.allCases) { series in
                                shelf(series)
                            }
                        }
                    } else {
                        IsleCatalogGrid(entries: filteredCatalog) { router.catalogDetail = $0 }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .isleScrollEdgeSafe()
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .sheet(item: $router.catalogDetail) { IsleBuildingDetailSheet(definition: $0) }
            .sheet(item: $reveal) { IsleUnboxRevealView(instance: $0.instance, isNewDiscovery: $0.isNewDiscovery, completesSeries: $0.completesSeries) }
            .navigationDestination(item: $router.catalogSeries) { IsleSeriesDetailView(series: $0) }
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
        let finished = IsleSeries.allCases.filter { $0.isComplete(in: world.discoveredKeys) }.count
        return IsleCard {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ISLE ATLAS")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.skyCyan)
                    Text("已收集 \(discovered) / \(total) 棟")
                        .font(IsleTheme.display(20, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text("收齊 \(finished)/\(IsleSeries.allCases.count) 個系列 · 保底 \(world.pityCounter)/\(IsleDropEngine.pityGuaranteeThreshold)")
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
        // 一種大小只找一次位置
        let roomy = Set(IsleFootprint.allCases.filter { IsleDropEngine.nextSpot(for: $0, in: world) != nil })
        let isFull = !stored.contains { roomy.contains($0.footprint) }
        return VStack(alignment: .leading, spacing: 8) {
            IsleSectionHeader("WAREHOUSE", title: "倉庫裡的建築", trailing: "\(stored.count) 棟")
            if isFull {
                Text("島上沒有夠大的空地了。到「今日島嶼」點「擺設」就能換這些上場，或「擴建」接一塊新板塊。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.mistSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(stored) { item in
                        let fits = roomy.contains(item.footprint)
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
                                    warehouseMessage = "\(item.definition.name) 已擺上島"
                                }
                            }
                            .font(IsleTheme.display(12, weight: .bold))
                            .foregroundStyle(fits ? IsleTheme.deepOceanSlate : IsleTheme.mistSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(fits ? IsleTheme.islandMint : IsleTheme.elevatedDeck)
                            .clipShape(Capsule())
                            .disabled(!fits)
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
            focusMinutes: IsleDayReport(in: store.state, on: Date()).score,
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
                    Text("保底啟動：必出傳奇")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.cautionYellow)
                }
            }
            HStack(spacing: 6) {
                oddsPill(.ed1Common, odds.ed1Percent)
                oddsPill(.ed2Craft, odds.ed2Percent)
                oddsPill(.ed3Landmark, odds.ed3Percent)
                oddsPill(.ed4Wonder, odds.ed4Percent)
            }
            Text("還有沒收集到的就不會抽到重複。想多蓋幾棟一樣的，點開那棟建築選「加蓋」。")
                .font(IsleTheme.body(11))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
    }

    private func oddsPill(_ rarity: BuildingRarity, _ pct: Int) -> some View {
        let color = rarity.color
        return VStack(spacing: 2) {
            Text(rarity.label).font(IsleTheme.eyebrow(10, weight: .bold)).foregroundStyle(color)
            Text("\(pct)%").font(IsleTheme.numeric(12, weight: .bold)).foregroundStyle(IsleTheme.foamIvory)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(color.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    private var filterControls: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(.series, title: "系列", color: IsleTheme.dawnAmber)
                ForEach(BuildingRarity.allCases) { rarity in
                    filterChip(.rarity(rarity), title: rarity.label, color: rarity.color)
                }
                filterChip(.easterEgg, title: "條件彩蛋", color: IsleTheme.skyCyan)
            }
        }
    }

    private func filterChip(_ value: Filter, title: String, color: Color) -> some View {
        let active = filter == value
        return Button(title) {
            HapticAlarmEngine.shared.playHardwareClick()
            filter = value
        }
        .font(IsleTheme.display(13, weight: .semibold))
        .foregroundStyle(active ? IsleTheme.deepOceanSlate : IsleTheme.foamIvory)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(active ? color : IsleTheme.islandSurface)
        .clipShape(Capsule())
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    /// 一個系列一排；點標題翻開整個系列。
    private func shelf(_ series: IsleSeries) -> some View {
        let keys = store.state.isleWorld.discoveredKeys
        let count = series.discoveredCount(in: keys)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.catalogSeries = series
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: series.symbolName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(series.color)
                        .frame(width: 40, height: 40)
                        .background(series.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(series.title)
                                .font(IsleTheme.display(18, weight: .bold))
                                .foregroundStyle(IsleTheme.foamIvory)
                            if store.state.isleWorld.wishSeries == series.rawValue {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(IsleTheme.dawnAmber)
                                    .accessibilityLabel("心願系列")
                            }
                        }
                        Text(series.blurb)
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.mistSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Group {
                        if count == series.entries.count {
                            Image(systemName: "checkmark.seal.fill").foregroundStyle(series.color)
                        } else {
                            Text("\(count)/\(series.entries.count)").foregroundStyle(IsleTheme.foamIvory)
                        }
                    }
                    .font(IsleTheme.numeric(14, weight: .bold))
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(series.title)，已收集 \(count) 棟，共 \(series.entries.count) 棟")

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 10) {
                    ForEach(series.entries) { def in
                        IsleCatalogCard(definition: def, isCompact: true) { router.catalogDetail = def }
                            .frame(width: 132)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, -16)
        }
    }
}

/// 兩欄的圖鑑格。
struct IsleCatalogGrid: View {
    let entries: [IsleBuildingDefinition]
    let onOpen: (IsleBuildingDefinition) -> Void

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(entries) { def in
                IsleCatalogCard(definition: def) { onOpen(def) }
            }
        }
    }
}

/// 一棟建築的卡片；還沒收集到的只露出剪影。
struct IsleCatalogCard: View {
    let definition: IsleBuildingDefinition
    var isCompact = false
    let onOpen: () -> Void

    var body: some View {
        let world = PhonebiaStore.shared.state.isleWorld
        let isUnlocked = world.discoveredKeys.contains(definition.key)
        let isRuined = world.buildings.contains { $0.buildingKey == definition.key && $0.isRuined }
        Button {
            HapticAlarmEngine.shared.playHardwareClick()
            onOpen()
        } label: {
            card(isUnlocked: isUnlocked, isRuined: isRuined)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isUnlocked ? "\(definition.name)，\(definition.rarity.label)" : "未解鎖建築，\(definition.unlockHint)")
    }

    private func card(isUnlocked: Bool, isRuined: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            IsleMiniatureView(definition: definition, silhouette: !isUnlocked, ruined: isRuined)
                .padding(6)
                .frame(maxWidth: .infinity)
                .frame(height: isCompact ? 112 : 138)
                .background(IsleMiniatureBackdrop().opacity(isUnlocked ? 1 : 0.28))
                .overlay(alignment: .topTrailing) { badge(isUnlocked: isUnlocked) }
                .overlay(alignment: .topLeading) {
                    if isRuined || !isUnlocked {
                        Image(systemName: isRuined ? "flame.fill" : "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(isRuined ? IsleTheme.cautionYellow : IsleTheme.mistSecondary)
                            .padding(5)
                            .background(IsleTheme.deepOceanSlate.opacity(0.82))
                            .clipShape(Circle())
                            .padding(7)
                    }
                }
                .clipped()
            VStack(alignment: .leading, spacing: 3) {
                Text(isUnlocked ? definition.name : "？？？")
                    .font(IsleTheme.display(isCompact ? 13 : 15, weight: .bold))
                    .foregroundStyle(isUnlocked ? IsleTheme.foamIvory : IsleTheme.mistSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if isCompact {
                    Text("佔地 \(definition.footprint.title)")
                        .font(IsleTheme.body(11))
                        .foregroundStyle(IsleTheme.mistSecondary)
                } else {
                    Text(isUnlocked ? definition.subtitle : definition.unlockHint)
                        .font(IsleTheme.body(11))
                        .foregroundStyle(IsleTheme.mistSecondary)
                        .lineLimit(2, reservesSpace: true)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(isCompact ? 10 : 12)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(isRuined ? IsleTheme.breakingRed.opacity(0.16) : IsleTheme.islandSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isUnlocked ? definition.rarity.color.opacity(0.38) : IsleTheme.hairline, lineWidth: 0.7)
        )
    }

    private func badge(isUnlocked: Bool) -> some View {
        Text(definition.rarity.label)
            .font(IsleTheme.eyebrow(10, weight: .bold))
            .foregroundStyle(isUnlocked ? definition.rarity.color : IsleTheme.mistSecondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(IsleTheme.deepOceanSlate.opacity(0.82))
            .clipShape(Capsule())
            .padding(7)
    }
}

/// 一個系列的專頁：進度、集滿獎勵、設為心願，以及 12 棟建築。
struct IsleSeriesDetailView: View {
    let series: IsleSeries
    @State private var store = PhonebiaStore.shared
    @State private var detailTarget: IsleBuildingDefinition?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                hero
                wishButton
                IsleCatalogGrid(entries: series.entries) { detailTarget = $0 }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .isleScrollEdgeSafe()
        .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
        .navigationTitle(series.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $detailTarget) { IsleBuildingDetailSheet(definition: $0) }
    }

    private var hero: some View {
        let keys = store.state.isleWorld.discoveredKeys
        let count = series.discoveredCount(in: keys), total = series.entries.count
        return VStack(alignment: .leading, spacing: 14) {
            // 這個系列最珍貴的幾棟並排當封面
            HStack(alignment: .bottom, spacing: -14) {
                ForEach(series.entries.suffix(3)) { def in
                    IsleMiniatureView(definition: def, time: .dusk, silhouette: !keys.contains(def.key))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 150)
            VStack(alignment: .leading, spacing: 6) {
                Label(series.title, systemImage: series.symbolName)
                    .font(IsleTheme.display(26, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Text(series.blurb)
                    .font(IsleTheme.body(14))
                    .foregroundStyle(IsleTheme.foamIvory.opacity(0.85))
            }
            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: Double(count), total: Double(max(1, total)))
                    .tint(series.color)
                Text(count == total ? "全系列收齊，已經送你一塊新板塊。" : "收集 \(count)/\(total) 棟，收齊送一塊新板塊")
                    .font(IsleTheme.body(12, weight: .medium))
                    .foregroundStyle(IsleTheme.foamIvory)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [series.color.opacity(0.42), series.color.opacity(0.10)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(series.color.opacity(0.35), lineWidth: 0.8))
    }

    @ViewBuilder
    private var wishButton: some View {
        let isWish = store.state.isleWorld.wishSeries == series.rawValue
        if !series.isComplete(in: store.state.isleWorld.discoveredKeys) || isWish {
            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                store.setWishSeries(isWish ? nil : series)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isWish ? "star.fill" : "star")
                        .font(.title3)
                        .foregroundStyle(IsleTheme.dawnAmber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isWish ? "這是你的心願系列" : "設為心願系列")
                            .font(IsleTheme.display(15, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Text("大約一半的禮盒會開出這個系列還沒收集到的建築")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(IsleTheme.islandSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(isWish ? IsleTheme.dawnAmber : IsleTheme.hairline, lineWidth: isWish ? 1.5 : 0.7)
                )
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isWish ? .isSelected : [])
        }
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
