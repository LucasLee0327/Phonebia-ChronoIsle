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
    public var id: UUID { instance.id }

    public init(instance: IsleBuildingInstance, isNewDiscovery: Bool) {
        self.instance = instance
        self.isNewDiscovery = isNewDiscovery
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
    /// 否則計數停在 7 時，囤箱不拆會讓後面每一箱都必出 ED.IV。
    public static func effectivePityCounter(in world: IsleWorldState) -> Int {
        world.unopenedGifts.reduce(world.pityCounter) { counter, gift in
            gift.definition.rarity == .ed4Wonder ? 0 : counter + 1
        }
    }

    /// 還沒被發現的條件彩蛋不會進入隨機池（要靠達成條件取得），
    /// 除非它的提示文字寫明可由保底／神物開出。
    public static func isInRandomPool(_ def: IsleBuildingDefinition, knownKeys: Set<String>) -> Bool {
        !def.isConditionalEasterEgg || def.canDropRandomly || knownKeys.contains(def.key)
    }

    /// 下一個自動落成的位置：先用最新開墾的島，並避開正前方、正後方已有建築的格子，
    /// 新建築才不會一落成就被擋住。
    public static func nextEmptyTile(in world: IsleWorldState) -> IsleTile? {
        let occupied = Set(world.placedBuildings.map(\.tile))
        // 螢幕上會互相遮擋的相對位置與嚴重程度；正對角（同一直線上）最嚴重
        let shadows: [(Int, Int, Int)] = [(1, 1, 8), (1, 0, 4), (0, 1, 4), (2, 2, 2), (2, 1, 1), (1, 2, 1)]
        func crowding(_ tile: IsleTile) -> Int {
            shadows.reduce(0) { sum, shadow in
                // 只看同一座島：島與島之間隔著海，不會互相擋
                [IsleTile(tile.x + shadow.0, tile.y + shadow.1), IsleTile(tile.x - shadow.0, tile.y - shadow.1)]
                    .reduce(sum) { $0 + ($1.plot == tile.plot && occupied.contains($1) ? shadow.2 : 0) }
            }
        }
        for land in world.lands.reversed() {
            let open = land.tiles.filter { !occupied.contains($0) }
            let ranked = open.map { tile in
                (tile, crowding(tile), abs(tile.localX - 2) + abs(tile.localY - 2))
            }
            // tiles 本身的順序固定，min 會取第一個最小值，結果永遠一致
            if let best = ranked.min(by: { ($0.1, $0.2) < ($1.1, $1.2) }) { return best.0 }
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
        randomRoll: Int? = nil
    ) -> IsleBuildingDefinition {
        let hour = calendar.component(.hour, from: date)
        let known = knownKeys(in: world)

        // Check conditional easter eggs first if not yet discovered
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

        for candidate in conditionalCandidates {
            if candidate.condition && !known.contains(candidate.key),
               let def = IsleBuildingCatalog.byKey[candidate.key] {
                return def
            }
        }

        // Roll rarity and prefer undiscovered buildings in that tier
        let rolledRarity = rollRarity(
            focusMinutes: focusMinutes,
            streakDays: streakDays,
            pityCounter: effectivePityCounter(in: world),
            randomPercent: randomRoll
        )

        let tierPool = IsleBuildingCatalog.allEntries.filter {
            $0.rarity == rolledRarity && isInRandomPool($0, knownKeys: known)
        }
        let undiscoveredTier = tierPool.filter { !known.contains($0.key) }
        let pool = undiscoveredTier.isEmpty ? (tierPool.isEmpty ? IsleBuildingCatalog.allEntries : tierPool) : undiscoveredTier
        return pool.randomElement() ?? IsleBuildingCatalog.allEntries[0]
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
        let tile = nextEmptyTile(in: world)
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let reasonText = trimmed.isEmpty
            ? "完成 \(focusMinutes) 分鐘專注開工"
            : "完成工程《\(trimmed)》· \(focusMinutes) 分鐘"

        let instance = IsleBuildingInstance(
            buildingKey: def.key,
            gridX: tile?.x ?? 2,
            gridY: tile?.y ?? 2,
            unlockedAt: date,
            earnedReason: reasonText,
            isGiftBox: true,
            isRuined: false,
            isInWarehouse: tile == nil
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
        if def.rarity == .ed4Wonder {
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

    @discardableResult
    public static func moveBuilding(
        id: UUID,
        toX gx: Int,
        toY gy: Int,
        in world: inout IsleWorldState
    ) -> Bool {
        let tile = IsleTile(gx, gy)
        guard world.isLand(tile), let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return false }
        if let standing = world.building(at: tile), standing.id != id { return false }
        world.buildings[idx].tile = tile
        world.buildings[idx].isInWarehouse = false
        return true
    }

    public enum Placement: Equatable, Sendable {
        case placed
        /// 和島上另一棟對調。
        case swapped(UUID)
        /// 從倉庫拿出來，換原本那棟進倉庫。
        case replaced(UUID)
    }

    /// 擺設模式的擺放：空地直接放；有建築就對調，從倉庫來的則把原本那棟換回倉庫。
    @discardableResult
    public static func place(id: UUID, at tile: IsleTile, in world: inout IsleWorldState) -> Placement? {
        guard let idx = world.buildings.firstIndex(where: { $0.id == id }) else { return nil }
        guard let other = world.building(at: tile), other.id != id,
              let otherIdx = world.buildings.firstIndex(where: { $0.id == other.id }) else {
            return moveBuilding(id: id, toX: tile.x, toY: tile.y, in: &world) ? .placed : nil
        }
        let fromWarehouse = world.buildings[idx].isInWarehouse
        if fromWarehouse {
            world.buildings[otherIdx].isInWarehouse = true
        } else {
            world.buildings[otherIdx].tile = world.buildings[idx].tile
        }
        world.buildings[idx].tile = tile
        world.buildings[idx].isInWarehouse = false
        return fromWarehouse ? .replaced(other.id) : .swapped(other.id)
    }

    /// 重新安排一座島，讓每棟盡量不被擋住。
    public static func tidy(_ plot: IslePlot, in world: inout IsleWorldState) {
        guard let land = world.lands.first(where: { $0.plot == plot }) else { return }
        let spots = IsleSightline.arrangement(of: world.buildings(on: plot), on: land)
        for index in world.buildings.indices {
            if let tile = spots[world.buildings[index].id] { world.buildings[index].tile = tile }
        }
    }

    /// 平均分配到每座島，再逐島整理。只搬必要的棟數，倉庫不動。
    public static func tidyAll(in world: inout IsleWorldState) {
        while true {
            let counts = world.lands.map { world.buildings(on: $0.plot).count }
            // 島的大小不同，已經滿的島不能再收
            let roomy = world.lands.indices.filter { counts[$0] < world.lands[$0].shape.capacity }
            guard let from = world.lands.indices.max(by: { counts[$0] < counts[$1] }),
                  let to = roomy.min(by: { counts[$0] < counts[$1] }), counts[from] - counts[to] > 1,
                  let moving = world.buildings.lastIndex(where: { !$0.isInWarehouse && $0.tile.plot == world.lands[from].plot }),
                  let spot = world.lands[to].tiles.first(where: { world.building(at: $0) == nil }) else { break }
            world.buildings[moving].tile = spot
        }
        for plot in world.plots { tidy(plot, in: &world) }
    }

    /// 某一刻的擺設，給「復原」用。
    public struct Layout: Equatable, Sendable {
        struct Spot: Equatable, Sendable {
            let tile: IsleTile
            let isInWarehouse: Bool
        }
        let spots: [UUID: Spot]

        public init(_ world: IsleWorldState) {
            spots = Dictionary(
                world.buildings.map { ($0.id, Spot(tile: $0.tile, isInWarehouse: $0.isInWarehouse)) },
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
            world.buildings[index].isInWarehouse = spot.isInWarehouse
            if !spot.isInWarehouse { taken.insert(spot.tile) }
        }
        for index in newcomers where !taken.insert(world.buildings[index].tile).inserted {
            world.buildings[index].isInWarehouse = true
            if let free = nextEmptyTile(in: world) {
                world.buildings[index].tile = free
                world.buildings[index].isInWarehouse = false
                taken.insert(free)
            }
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
            (0, 0, "amber_observatory", "23:15 守住無破戒 · 45 分鐘"),
            (2, 0, "sky_ferris_wheel", "週末兩場 45 分鐘 · 累計 3h"),
            (4, 0, "harbor_lighthouse", "深夜對焦 35 分鐘落成"),
            (1, 1, "sakura_cabin", "晨間無滑手機 20 分鐘落成"),
            (3, 1, "floating_glass_library", "導流 Anki 學習達 5 次彩蛋"),
            (2, 2, "golden_phone_monument", "連續 7 天零未修復廢墟鎮島"),
            (0, 3, "windmill_mill", "下午閱讀專注 25 分鐘落成"),
            (4, 3, "midnight_ramen_stall", "凌晨 01:20 守住限定彩蛋"),
            (1, 4, "red_brick_bakery", "午間專注 15 分鐘快閃落成"),
            (3, 4, "morning_onsen_inn", "清晨 07:10 第一場開工限定"),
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
