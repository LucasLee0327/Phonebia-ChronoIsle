import Foundation

public struct IsleRarityOdds: Hashable, Sendable {
    public let ed1Percent: Int
    public let ed2Percent: Int
    public let ed3Percent: Int
    public let ed4Percent: Int
    public let pityActive: Bool
}

/// 開箱結果，供揭曉畫面呈現。
public struct IsleUnboxReveal: Identifiable, Equatable {
    public let instance: IsleBuildingInstance
    public let isNewDiscovery: Bool
    /// 這一箱剛好把整個系列收齊。
    public let completesSeries: Bool
    public var id: UUID { instance.id }

    public init(instance: IsleBuildingInstance, isNewDiscovery: Bool, completesSeries: Bool = false) {
        self.instance = instance
        self.isNewDiscovery = isNewDiscovery
        self.completesSeries = completesSeries
    }
}

public enum IsleDropEngine {
    public static let pityGuaranteeThreshold = 7

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    public static func rarityOdds(
        focusMinutes: Int,
        streakDays: Int,
        pityCounter: Int
    ) -> IsleRarityOdds {
        if pityCounter >= pityGuaranteeThreshold {
            return IsleRarityOdds(ed1Percent: 0, ed2Percent: 0, ed3Percent: 0, ed4Percent: 100, pityActive: true)
        }
        let bonus = min(22, focusMinutes / 5 + streakDays * 2 + pityCounter * 2)
        let ed4 = min(35, 3 + max(0, pityCounter - 2) * 3 + streakDays)
        let ed3 = min(40, 12 + bonus / 2)
        let ed2 = min(42, 30 + bonus / 3)
        let ed1 = max(5, 100 - ed4 - ed3 - ed2)
        let sum = ed1 + ed2 + ed3 + ed4
        let norm1 = max(0, ed1 - (sum - 100))
        return IsleRarityOdds(ed1Percent: norm1, ed2Percent: ed2, ed3Percent: ed3, ed4Percent: ed4, pityActive: false)
    }

    public static func rollRarity(
        focusMinutes: Int,
        streakDays: Int,
        pityCounter: Int,
        randomPercent: Int? = nil
    ) -> BuildingRarity {
        let odds = rarityOdds(focusMinutes: focusMinutes, streakDays: streakDays, pityCounter: pityCounter)
        if odds.pityActive { return .ed4Wonder }
        let roll = randomPercent.map { max(1, min(100, $0)) } ?? Int.random(in: 1...100)
        if roll <= odds.ed4Percent { return .ed4Wonder }
        if roll <= odds.ed4Percent + odds.ed3Percent { return .ed3Landmark }
        if roll <= odds.ed4Percent + odds.ed3Percent + odds.ed2Percent { return .ed2Craft }
        return .ed1Common
    }

    /// 已經擁有（或已經在未拆禮盒裡）的建築，抽選時視為「已知」，避免一口氣囤好幾箱卻開出同一棟。
    public static func knownKeys(in world: IsleWorldState) -> Set<String> {
        world.discoveredKeys.union(world.unopenedGifts.map(\.buildingKey))
    }

    /// 保底計數只在拆箱時更新；若有未拆的禮盒，先把它們「拆開後」的計數推算出來，
    /// 否則計數停在 7 時，囤箱不拆會讓後面每一箱都必出傳奇。
    public static func effectivePityCounter(in world: IsleWorldState) -> Int {
        world.unopenedGifts.filter { !$0.isOrdered }.reduce(world.pityCounter) { counter, gift in
            gift.definition.rarity == .ed4Wonder ? 0 : counter + 1
        }
    }

    /// 還沒被發現的條件彩蛋不會進入隨機池（要靠達成條件取得），
    /// 除非它的提示文字寫明可由保底／神物開出。
    public static func isInRandomPool(_ def: IsleBuildingDefinition, knownKeys: Set<String>) -> Bool {
        !def.isConditionalEasterEgg || def.canDropRandomly || knownKeys.contains(def.key)
    }

    /// 下一個自動落成的位置與方向：先用最新開墾的板塊，避開前後已有建築的格子，
    /// 新建築才不會一落成就被擋住；旁邊剛好有路時，門口朝著路。
    public static func nextSpot(for footprint: IsleFootprint, in world: IsleWorldState) -> (tile: IsleTile, turn: Int)? {
        let ground = world.ground
        let occupied = Set(world.placedBuildings.flatMap(\.cells))
        // 螢幕上會互相遮擋的相對位置與嚴重程度；正對角（同一直線上）最嚴重
        let shadows: [(Int, Int, Int)] = [(1, 1, 8), (1, 0, 4), (0, 1, 4), (2, 2, 2), (2, 1, 1), (1, 2, 1)]
        func crowding(_ cells: [IsleTile]) -> Int {
            var sum = 0
            for cell in cells {
                for shadow in shadows {
                    if occupied.contains(IsleTile(cell.x + shadow.0, cell.y + shadow.1)) { sum += shadow.2 }
                    if occupied.contains(IsleTile(cell.x - shadow.0, cell.y - shadow.1)) { sum += shadow.2 }
                }
            }
            return sum
        }
        func facesRoad(_ cells: [IsleTile], _ turn: Int) -> Bool {
            let step = IsleTile(0, 1).turned(turn)
            return cells.contains { ground.cell($0 + step)?.ground.isPath ?? false }
        }
        for land in world.lands.reversed() {
            var best: (score: (Int, Int, Int), tile: IsleTile, turn: Int)?
            for tile in land.tiles where !occupied.contains(tile) {
                // 只用正面看得到的兩個方向
                for turn in 0..<2 {
                    let cells = footprint.cells(turn: turn).map { $0 + tile }
                    guard ground.accepts(cells), occupied.isDisjoint(with: cells) else { continue }
                    let score = (
                        crowding(cells), facesRoad(cells, turn) ? 0 : 1,
                        abs(tile.localX - 2) + abs(tile.localY - 2)
                    )
                    if best.map({ score < $0.score }) ?? true { best = (score, tile, turn) }
                }
            }
            if let best { return (best.tile, best.turn) }
        }
        return nil
    }

    public static func pickBuildingDefinition(
        world: IsleWorldState,
        focusMinutes: Int,
        streakDays: Int,
        studyRedirectCount: Int,
        totalCompletedSessions: Int,
        todaySessionCount: Int,
        totalFocusMinutes: Int = 0,
        at date: Date,
        calendar: Calendar = .current,
        randomRoll: Int? = nil,
        wishGranted: Bool? = nil
    ) -> IsleBuildingDefinition {
        let eggs = earnedEggs(
            world: world, focusMinutes: focusMinutes, streakDays: streakDays, studyRedirectCount: studyRedirectCount,
            totalCompletedSessions: totalCompletedSessions, todaySessionCount: todaySessionCount,
            totalFocusMinutes: totalFocusMinutes, at: date, calendar: calendar
        )
        if let def = eggs.first.flatMap({ IsleBuildingCatalog.byKey[$0] }) { return def }
        return randomDefinition(
            world: world, focusMinutes: focusMinutes, streakDays: streakDays, randomRoll: randomRoll, wishGranted: wishGranted
        )
    }

    /// 條件已經達成、還沒拿到也還沒排隊的彩蛋，越難的排越前面。
    public static func earnedEggs(
        world: IsleWorldState,
        focusMinutes: Int,
        streakDays: Int,
        studyRedirectCount: Int,
        totalCompletedSessions: Int,
        todaySessionCount: Int,
        totalFocusMinutes: Int,
        at date: Date,
        calendar: Calendar = .current
    ) -> [String] {
        let hour = calendar.component(.hour, from: date)
        let known = knownKeys(in: world).union(world.pendingEggs)
        let conditionalCandidates: [(condition: Bool, key: String)] = [
            (totalCompletedSessions >= 100, "century_clock_tower"),
            (streakDays >= 14 && !world.hasUnfixedRuins, "moonlit_pagoda"),
            (world.totalRuinsRepaired >= 10, "phoenix_treehouse"),
            (focusMinutes >= 90, "night_express_tram"),
            (hour >= 0 && hour < 3, "midnight_ramen_stall"),
            (hour >= 4 && hour < 6, "first_light_shrine"),
            (hour >= 6 && hour < 9, "morning_onsen_inn"),
            (studyRedirectCount >= 5, "floating_glass_library"),
            (streakDays >= 7 && !world.hasUnfixedRuins, "golden_phone_monument"),
            (hour >= 21 && todaySessionCount >= 3, "neon_arcade_tower"),
            (focusMinutes >= 45, "emerald_greenhouse"),
            (calendar.isDateInWeekend(date) && todaySessionCount >= 2, "weekend_rainbow_balloon"),
            (todaySessionCount >= 2, "starlit_onsen"),
            (studyRedirectCount >= 3 || world.totalRuinsRepaired >= 3, "night_bento_cart"),
            (totalCompletedSessions >= 20, "crown_aurora_monument"),
            (totalFocusMinutes >= 600, "polar_observatory"),
            (totalFocusMinutes >= 180, "sky_ferris_wheel"),
        ]

        return conditionalCandidates.filter { $0.condition && !known.contains($0.key) }.map(\.key)
    }

    /// 一般抽選：只要還有沒收集到的，就不會抽到重複。
    public static func randomDefinition(
        world: IsleWorldState,
        focusMinutes: Int,
        streakDays: Int,
        randomRoll: Int? = nil,
        wishGranted: Bool? = nil
    ) -> IsleBuildingDefinition {
        let known = knownKeys(in: world)
        // Roll rarity and prefer undiscovered buildings in that tier
        let rolledRarity = rollRarity(
            focusMinutes: focusMinutes,
            streakDays: streakDays,
            pityCounter: effectivePityCounter(in: world),
            randomPercent: randomRoll
        )

        if let wish = world.wishSeries.flatMap(IsleSeries.init(rawValue:)), wishGranted ?? Bool.random(),
           let def = wishedDefinition(from: wish, rarity: rolledRarity, known: known) {
            return def
        }

        let candidates = IsleBuildingCatalog.allEntries.filter { isInRandomPool($0, knownKeys: known) }
        // 這個稀有度收齊了就往下找，下面也收齊再往上找；全部收齊之後才會重複
        let rank = rolledRarity.tierRank
        for tier in Array((1...rank).reversed()) + Array((rank + 1)..<5) {
            let fresh = candidates.filter { $0.rarity.tierRank == tier && !known.contains($0.key) }
            if let hit = fresh.randomElement() { return hit }
        }
        return candidates.filter { $0.rarity == rolledRarity }.randomElement() ?? IsleBuildingCatalog.allEntries[0]
    }

    /// 心願系列裡還沒蒐集到的一棟。抽到的稀有度在這個系列已經收齊時，往下找一級；
    /// 抽到傳奇時不降級，改回一般抽選，保底才不會縮水。
    static func wishedDefinition(from series: IsleSeries, rarity: BuildingRarity, known: Set<String>) -> IsleBuildingDefinition? {
        let open = series.entries.filter { !known.contains($0.key) && isInRandomPool($0, knownKeys: known) }
        if let hit = open.filter({ $0.rarity == rarity }).randomElement() { return hit }
        guard rarity != .ed4Wonder else { return nil }
        let lower = open.filter { $0.rarity.tierRank < rarity.tierRank }
        guard let rank = lower.map(\.rarity.tierRank).max() else { return nil }
        return lower.filter { $0.rarity.tierRank == rank }.randomElement()
    }

    @discardableResult
    public static func spawnGiftBox(
        into world: inout IsleWorldState,
        title: String,
        focusMinutes: Int,
        streakDays: Int,
        studyRedirectCount: Int,
        totalCompletedSessions: Int,
        todaySessionCount: Int,
        totalFocusMinutes: Int = 0,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> IsleBuildingInstance {
        let def = pickBuildingDefinition(
            world: world,
            focusMinutes: focusMinutes,
            streakDays: streakDays,
            studyRedirectCount: studyRedirectCount,
            totalCompletedSessions: totalCompletedSessions,
            todaySessionCount: todaySessionCount,
            totalFocusMinutes: totalFocusMinutes,
            at: date,
            calendar: calendar
        )
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let reasonText = trimmed.isEmpty
            ? "完成 \(focusMinutes) 分鐘專注開工"
            : "完成工程《\(trimmed)》· \(focusMinutes) 分鐘"
        return drop(def, into: &world, reason: reasonText, at: date)
    }

    /// 把一箱建築放上島；沒有夠大的空地就先進倉庫。
    static func drop(
        _ def: IsleBuildingDefinition, into world: inout IsleWorldState, reason: String, isOrdered: Bool = false, at date: Date
    ) -> IsleBuildingInstance {
        let spot = nextSpot(for: def.footprint, in: world)
        let instance = IsleBuildingInstance(
            buildingKey: def.key,
            gridX: spot?.tile.x ?? 2,
            gridY: spot?.tile.y ?? 2,
            unlockedAt: date,
            earnedReason: reason,
            isGiftBox: true,
            isRuined: false,
            isInWarehouse: spot == nil,
            turn: spot?.turn ?? 0,
            isOrdered: isOrdered
        )
        world.buildings.append(instance)
        return instance
    }

    @discardableResult
    public static func unboxGift(id: UUID, in world: inout IsleWorldState) -> IsleBuildingInstance? {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id && $0.isGiftBox }) else {
            return nil
        }
        world.buildings[idx].isGiftBox = false
        let def = world.buildings[idx].definition
        world.discoveredKeys.insert(def.key)
        world.totalGiftsUnboxed += 1
        if world.buildings[idx].isOrdered {
            // 加蓋是自己選的，不算抽選，保底不增也不減
        } else if def.rarity == .ed4Wonder {
            world.pityCounter = 0
        } else {
            world.pityCounter += 1
        }
        return world.buildings[idx]
    }

    /// Ruins the most recently unlocked intact building on the island (never permanently deletes it!).
    @discardableResult
    public static func ruinLatestIntactBuilding(in world: inout IsleWorldState) -> IsleBuildingInstance? {
        guard let idx = world.buildings.indices.reversed().first(where: {
            !world.buildings[$0].isRuined && !world.buildings[$0].isGiftBox && !world.buildings[$0].isInWarehouse
        }) else {
            return nil
        }
        world.buildings[idx].isRuined = true
        world.totalBuildingsRuined += 1
        return world.buildings[idx]
    }

    @discardableResult
    public static func repairBuilding(
        id: UUID? = nil,
        in world: inout IsleWorldState,
        at date: Date = Date()
    ) -> IsleBuildingInstance? {
        let targetIndex: Int?
        if let id {
            targetIndex = world.buildings.firstIndex(where: { $0.id == id && $0.isRuined })
        } else {
            targetIndex = world.buildings.firstIndex(where: { $0.isRuined && !$0.isGiftBox })
        }
        guard let idx = targetIndex else { return nil }
        world.buildings[idx].isRuined = false
        world.buildings[idx].repairedAt = date
        world.totalRuinsRepaired += 1
        return world.buildings[idx]
    }

    // MARK: - 擺放

    /// 點了 `tile` 之後，基準格該放哪裡，整棟才會蓋住那一格又不碰到 `taken`。優先讓點的那格就是基準格。
    static func anchor(
        for item: IsleBuildingInstance, covering tile: IsleTile, avoiding taken: Set<IsleTile>, on ground: IsleGroundMap
    ) -> IsleTile? {
        let offsets = item.footprint.cells(turn: item.turn)
        return offsets.map { tile - $0 }.first { anchor in
            let cells = offsets.map { $0 + anchor }
            return cells.allSatisfy { !taken.contains($0) } && ground.accepts(cells)
        }
    }

    /// 放到剛好以 `(gx, gy)` 為基準格的空地；放不下就不動。
    @discardableResult
    public static func moveBuilding(
        id: UUID,
        toX gx: Int,
        toY gy: Int,
        in world: inout IsleWorldState
    ) -> Bool {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return false }
        let tile = IsleTile(gx, gy), cells = world.buildings[idx].cells(at: tile, turn: world.buildings[idx].turn)
        let occupancy = world.occupancy
        guard world.ground.accepts(cells), cells.allSatisfy({ (occupancy[$0] ?? id) == id }) else { return false }
        world.buildings[idx].tile = tile
        world.buildings[idx].isInWarehouse = false
        return true
    }

    public enum Placement: Equatable, Sendable {
        case placed
        /// 和島上另一棟對調。
        case swapped(UUID)
        /// 佔地不同、沒辦法對調，或是從倉庫拿出來的：原本站在那裡的收進倉庫。
        case replaced([UUID])
    }

    /// 擺設模式的擺放：空地直接放；有一樣大的建築就對調；其他情況把擋到的收進倉庫。
    /// `tile` 是點到的那一格，建築會自動挪到蓋得住它的位置。
    @discardableResult
    public static func place(id: UUID, at tile: IsleTile, in world: inout IsleWorldState) -> Placement? {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return nil }
        let item = world.buildings[idx], ground = world.ground
        var occupancy = world.occupancy
        for cell in item.cells where occupancy[cell] == id { occupancy[cell] = nil }

        if let anchor = anchor(for: item, covering: tile, avoiding: Set(occupancy.keys), on: ground) {
            world.buildings[idx].tile = anchor
            world.buildings[idx].isInWarehouse = false
            return .placed
        }
        // 對調：佔地完全相同的兩棟直接互換位置
        if !item.isInWarehouse, let otherID = occupancy[tile], let other = world.buildings.firstIndex(where: { $0.id == otherID }),
           world.buildings[other].footprint == item.footprint {
            let there = world.buildings[other]
            world.buildings[idx].tile = there.tile
            world.buildings[other].tile = item.tile
            // 單格的各自保持方向；多格的要連方向一起換，才剛好填滿對方的位置
            if item.footprint != .single {
                world.buildings[idx].turn = there.turn
                world.buildings[other].turn = item.turn
            }
            return .swapped(otherID)
        }
        guard let anchor = anchor(for: item, covering: tile, avoiding: [], on: ground) else { return nil }
        let displaced = Set(item.cells(at: anchor, turn: item.turn).compactMap { occupancy[$0] })
        for index in world.buildings.indices where displaced.contains(world.buildings[index].id) {
            world.buildings[index].isInWarehouse = true
        }
        world.buildings[idx].tile = anchor
        world.buildings[idx].isInWarehouse = false
        return .replaced(world.buildings.map(\.id).filter(displaced.contains))
    }

    /// 轉 90 度。轉過去會碰到別棟或道路時，先試著挪一格，再不行就直接轉到下一個放得下的方向。
    /// 轉 180 度佔的格子和原本一樣，所以除了直角形以外一定轉得動。
    @discardableResult
    public static func rotate(id: UUID, in world: inout IsleWorldState) -> Bool {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return false }
        let item = world.buildings[idx]
        guard !item.isInWarehouse else {
            world.buildings[idx].turn = (item.turn + 1) % 4
            return true
        }
        let ground = world.ground, old = item.cells
        let taken = Set(world.occupancy.filter { $0.value != id }.keys)
        func middle(_ cells: [IsleTile]) -> (x: Double, y: Double) {
            (Double(cells.reduce(0) { $0 + $1.x }) / Double(cells.count), Double(cells.reduce(0) { $0 + $1.y }) / Double(cells.count))
        }
        let center = middle(old)
        for step in 1...3 {
            let turn = (item.turn + step) % 4
            // 新舊位置至少重疊一格，看起來才像原地轉身；離原本的中心越近越好
            var spots: [(gap: Double, tile: IsleTile)] = []
            for cell in old {
                for offset in item.footprint.cells(turn: turn) {
                    let tile = cell - offset, c = middle(item.cells(at: tile, turn: turn))
                    let gap = (c.x - center.x) * (c.x - center.x) + (c.y - center.y) * (c.y - center.y)
                    spots.append((gap, tile))
                }
            }
            spots.sort { ($0.gap, $0.tile.y, $0.tile.x) < ($1.gap, $1.tile.y, $1.tile.x) }
            for spot in spots {
                let cells = item.cells(at: spot.tile, turn: turn)
                guard ground.accepts(cells), taken.isDisjoint(with: cells) else { continue }
                world.buildings[idx].tile = spot.tile
                world.buildings[idx].turn = turn
                return true
            }
        }
        return false
    }

    /// 重新安排一塊板塊，讓每棟盡量不被擋住。
    public static func tidy(_ plot: IslePlot, in world: inout IsleWorldState) {
        guard let land = world.lands.first(where: { $0.plot == plot }) else { return }
        let spots = IsleSightline.arrangement(on: land, in: world)
        for index in world.buildings.indices {
            if let tile = spots[world.buildings[index].id] { world.buildings[index].tile = tile }
        }
    }

    /// 平均分配到每塊板塊，再逐塊整理。只搬必要的棟數，倉庫不動。
    public static func tidyAll(in world: inout IsleWorldState) {
        let ground = world.ground
        for _ in 0..<(world.buildings.count * 2) {
            var used: [IslePlot: Int] = [:]
            for item in world.placedBuildings { used[item.tile.plot, default: 0] += item.footprint.size }
            func fullness(_ land: IsleLand, _ extra: Int = 0) -> Double {
                Double((used[land.plot] ?? 0) + extra) / Double(max(1, land.plate.capacity))
            }
            guard let from = world.lands.max(by: { fullness($0) < fullness($1) }),
                  let to = world.lands.min(by: { fullness($0) < fullness($1) }), from.plot != to.plot else { break }
            let taken = Set(world.occupancy.keys)
            var moved = false
            for index in world.buildings.indices.reversed() {
                let item = world.buildings[index]
                guard !item.isInWarehouse, item.tile.plot == from.plot,
                      fullness(to, item.footprint.size) < fullness(from) - 0.02 else { continue }
                let spot = to.tiles.first { tile in
                    let cells = item.cells(at: tile, turn: item.turn)
                    return ground.accepts(cells) && taken.isDisjoint(with: cells)
                }
                guard let spot else { continue }
                world.buildings[index].tile = spot
                moved = true
                break
            }
            if !moved { break }
        }
        for plot in world.plots { tidy(plot, in: &world) }
    }

    /// 某一刻的擺設，給「復原」用。
    public struct Layout: Equatable, Sendable {
        struct Spot: Equatable, Sendable {
            let tile: IsleTile
            let turn: Int
            let isInWarehouse: Bool
        }
        let spots: [UUID: Spot]

        public init(_ world: IsleWorldState) {
            spots = Dictionary(
                world.buildings.map { ($0.id, Spot(tile: $0.tile, turn: $0.turn, isInWarehouse: $0.isInWarehouse)) },
                uniquingKeysWith: { first, _ in first }
            )
        }
    }

    /// 只還原位置。擺設途中新落成的建築若剛好卡位，讓它改到別的空格，沒有空格才進倉庫。
    public static func restore(_ layout: Layout, in world: inout IsleWorldState) {
        var taken: Set<IsleTile> = []
        var newcomers: [Int] = []
        for index in world.buildings.indices {
            guard let spot = layout.spots[world.buildings[index].id] else {
                if !world.buildings[index].isInWarehouse { newcomers.append(index) }
                continue
            }
            world.buildings[index].tile = spot.tile
            world.buildings[index].turn = spot.turn
            world.buildings[index].isInWarehouse = spot.isInWarehouse
            if !spot.isInWarehouse { taken.formUnion(world.buildings[index].cells) }
        }
        for index in newcomers {
            if !taken.isDisjoint(with: world.buildings[index].cells) {
                world.buildings[index].isInWarehouse = true
                if let free = nextSpot(for: world.buildings[index].footprint, in: world) {
                    world.buildings[index].tile = free.tile
                    world.buildings[index].turn = free.turn
                    world.buildings[index].isInWarehouse = false
                }
            }
            if !world.buildings[index].isInWarehouse { taken.formUnion(world.buildings[index].cells) }
        }
    }

    @discardableResult
    public static func moveToWarehouse(id: UUID, in world: inout IsleWorldState) -> Bool {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return false }
        world.buildings[idx].isInWarehouse = true
        return true
    }

    public static func seededShowcaseWorld(now: Date = Date()) -> IsleWorldState {
        let layout: [(Int, Int, String, String)] = [
            (0, 0, "blossom_keep", "連續 7 天守住深夜時段"),
            (3, 0, "sky_ferris_wheel", "週末兩場 45 分鐘 · 累計 3h"),
            (4, 1, "harbor_lighthouse", "深夜對焦 35 分鐘落成"),
            (2, 1, "golden_phone_monument", "連續 7 天零未修復廢墟鎮島"),
            (2, 2, "country_station", "通勤路上專注 30 分鐘"),
            (4, 2, "hot_air_balloon", "週六上午專注 60 分鐘"),
            (3, 3, "sakura_cabin", "晨間無滑手機 20 分鐘落成"),
            (0, 3, "cloud_ryokan", "清晨 07:10 第一場開工"),
            (2, 4, "night_market", "完成期中報告 · 90 分鐘"),
            (0, 5, "midnight_ramen_stall", "凌晨 01:20 守住限定彩蛋"),
        ]
        let items = layout.enumerated().map { idx, tuple in
            IsleBuildingInstance(
                buildingKey: tuple.2,
                gridX: tuple.0,
                gridY: tuple.1,
                unlockedAt: now.addingTimeInterval(Double(-idx * 3600 * 6)),
                earnedReason: tuple.3
            )
        }
        return IsleWorldState(
            rendererStyle: .sky3D,
            timeOfDayPreference: .dusk,
            buildings: items,
            discoveredKeys: Set(layout.map { $0.2 }),
            pityCounter: 2,
            totalGiftsUnboxed: layout.count
        )
    }
}
