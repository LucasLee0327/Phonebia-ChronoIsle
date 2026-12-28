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

    /// Finds the first unoccupied (x, y) tile in a pleasing center-outward spiral on the 5×5 island.
    public static func nextEmptyTile(in world: IsleWorldState) -> (x: Int, y: Int)? {
        let occupied = Set(world.placedBuildings.map { "\($0.gridX),\($0.gridY)" })
        let candidates: [(Int, Int)] = (0..<IsleBuildingCatalog.gridSize).flatMap { x in
            (0..<IsleBuildingCatalog.gridSize).map { y in (x, y) }
        }.sorted { lhs, rhs in
            let dl = abs(lhs.0 - 2) + abs(lhs.1 - 2)
            let dr = abs(rhs.0 - 2) + abs(rhs.1 - 2)
            if dl != dr { return dl < dr }
            if lhs.1 != rhs.1 { return lhs.1 < rhs.1 }
            return lhs.0 < rhs.0
        }
        return candidates.first { !occupied.contains("\($0.0),\($0.1)") }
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
        guard (0..<IsleBuildingCatalog.gridSize).contains(gx),
              (0..<IsleBuildingCatalog.gridSize).contains(gy),
              let idx = world.buildings.firstIndex(where: { $0.id == id }) else {
            return false
        }
        let occupied = world.placedBuildings.contains { $0.id != id && $0.gridX == gx && $0.gridY == gy }
        guard !occupied else { return false }
        world.buildings[idx].gridX = gx
        world.buildings[idx].gridY = gy
        world.buildings[idx].isInWarehouse = false
        return true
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
