import XCTest
@testable import ChronoIsle

/// 圖鑑內容、系列與造型品質。
final class IsleCatalogTests: XCTestCase {
    private let all = IsleBuildingCatalog.allEntries

    func testCatalogHasOver200UniqueBuildings() {
        XCTAssertEqual(all.count, 204)
        XCTAssertEqual(Set(all.map(\.key)).count, all.count)
        XCTAssertEqual(Set(all.map(\.name)).count, all.count)
        XCTAssertEqual(Set(all.map(\.subtitle)).count, all.count)
        XCTAssertFalse(all.contains { $0.unlockHint.isEmpty || $0.subtitle.isEmpty })
        XCTAssertEqual(Set(all.compactMap(\.archetype)), Set(BuildingArchetype.allCases))
    }

    /// 使用者手機裡存的是這些識別碼，改名或刪除會讓建築變成別棟。
    func testOriginal42KeysNeverChange() {
        let original = [
            "harbor_lighthouse", "windmill_mill", "sakura_cabin", "red_brick_bakery", "cliff_windmill", "maple_teahouse", "harbor_bistro",
            "sky_ferris_wheel", "amber_observatory", "sunset_lighthouse", "canal_townhouses", "star_camp_tent", "mushroom_cottage", "koi_garden",
            "forest_treehouse", "mountain_shrine", "tram_stop", "mint_arcade_street", "clock_tower", "hot_air_balloon", "carousel",
            "five_story_pagoda", "cloud_castle", "star_rocket", "snow_globe", "golden_galleon", "midnight_ramen_stall", "morning_onsen_inn",
            "floating_glass_library", "golden_phone_monument", "neon_arcade_tower", "polar_observatory", "emerald_greenhouse", "starlit_onsen",
            "night_bento_cart", "crown_aurora_monument", "century_clock_tower", "moonlit_pagoda", "phoenix_treehouse", "night_express_tram",
            "first_light_shrine", "weekend_rainbow_balloon",
        ]
        XCTAssertEqual(all.prefix(42).map(\.key), original)
        XCTAssertTrue(all.prefix(42).allSatisfy { $0.footprint == .single }, "舊建築變大會把隔壁擠掉")
    }

    func testEverySeriesIsACompleteSet() {
        XCTAssertEqual(IsleSeries.allCases.count, 17)
        for series in IsleSeries.allCases {
            let entries = series.entries
            XCTAssertEqual(entries.count, IsleSeries.size, series.title)
            XCTAssertEqual(Set(entries.map(\.rarity)), Set(BuildingRarity.allCases), "\(series.title) 每種稀有度都要有")
            XCTAssertGreaterThanOrEqual(Set(entries.map(\.footprint)).count, 3, "\(series.title) 大小要有變化")
            XCTAssertEqual(entries.map(\.rarity.tierRank), entries.map(\.rarity.tierRank).sorted())
            XCTAssertTrue(series.isComplete(in: Set(entries.map(\.key))))
            XCTAssertFalse(series.isComplete(in: Set(entries.dropLast().map(\.key))))
        }
    }

    /// 大建築只是點綴：太多、太大會壓過整座島。
    func testBuildingSizesStayBalanced() {
        let big = all.filter { $0.footprint.size >= 2 }
        XCTAssertTrue((50...100).contains(big.count), "\(big.count)")
        XCTAssertLessThanOrEqual(all.map(\.footprint.size).max()!, 6)
        XCTAssertEqual(Set(all.map(\.footprint)), Set(IsleFootprint.allCases))
    }

    func testFootprintsTurnAroundTheirAnchor() {
        for footprint in IsleFootprint.allCases {
            XCTAssertEqual(footprint.cells.first, IsleTile(0, 0))
            XCTAssertEqual(footprint.cells(turn: 4), footprint.cells)
            XCTAssertEqual(Set((0..<4).map { footprint.cells(turn: $0).count }), [footprint.size])
            XCTAssertTrue((0..<4).allSatisfy { footprint.cells(turn: $0).contains(IsleTile(0, 0)) })
        }
        XCTAssertEqual(IsleTile(1, 0).turned(1), IsleTile(0, -1))
        XCTAssertEqual(IsleTile(0, 1).turned(1), IsleTile(1, 0))
    }

    /// 模型和佔地一起轉：轉了幾次都要剛好站在自己的格子上。
    func testTurnedModelsStayOnTheirCells() {
        for footprint in IsleFootprint.allCases {
            let def = all.first { $0.footprint == footprint && $0.archetype == nil }!
            for turn in 0..<4 {
                let item = IsleBuildingInstance(buildingKey: def.key, gridX: 0, gridY: 0, turn: turn)
                let cells = item.footprint.cells(turn: turn)
                for t in IsleBlueprints.model(for: item, time: .day).triangles() {
                    let inside = cells.contains { abs(t.a.x - Float($0.x)) < 0.56 && abs(t.a.z - Float($0.y)) < 0.56 }
                    if !inside { return XCTFail("\(def.name) 轉 \(turn) 次後跑到格子外面：\(t.a)") }
                }
            }
        }
    }

    // MARK: - 造型品質

    /// 舊版的窗戶和牆面疊在同一個平面上，轉動畫面時會閃爍、破圖。
    func testClassicBuildingsHaveNoRoughGeometry() { assertClean(0..<42) }
    func testSeriesBuildingsHaveNoRoughGeometryA() { assertClean(42..<84) }
    func testSeriesBuildingsHaveNoRoughGeometryB() { assertClean(84..<126) }
    func testSeriesBuildingsHaveNoRoughGeometryC() { assertClean(126..<166) }
    func testSeriesBuildingsHaveNoRoughGeometryD() { assertClean(166..<204) }

    private func assertClean(_ range: Range<Int>) {
        for def in all[range] {
            for time in [ResolvedTimeOfDay.day, .night] {
                let model = IsleBlueprints.model(for: def, time: time)
                XCTAssertGreaterThan(model.triangles().count, 60, def.key)
                let problems = IsleArtAudit.problems(in: model, footprint: def.footprint)
                XCTAssertTrue(problems.isEmpty, "\(def.name)（\(def.key)）：\(problems.joined(separator: "；"))")
            }
        }
    }

    func testAuditCatchesRoughGeometry() {
        let wall = IslePaint(0.8, 0.7, 0.6), glass = IslePaint(0.2, 0.4, 0.8)
        func problems(_ build: (IsleSculptor) -> Void) -> [String] {
            let s = IsleSculptor(origin: .zero)
            build(s)
            return IsleArtAudit.problems(in: s.model, footprint: .single)
        }
        XCTAssertTrue(problems { $0.box(0.6, 0.4, 0.6, 0, 0, 0, wall, bevel: 0) }.isEmpty)
        XCTAssertFalse(problems { $0.box(1.2, 0.4, 0.6, 0, 0, 0, wall, bevel: 0) }.isEmpty, "伸到隔壁格")
        XCTAssertFalse(problems {
            $0.box(0.6, 0.4, 0.6, 0, 0, 0, wall, bevel: 0)
            $0.box(0.2, 0.2, 0.2, 0, 0.1, 0.2, glass, bevel: 0)
        }.isEmpty, "兩片不同顏色的面貼在一起會閃爍")
    }

    // MARK: - 心願系列

    func testWishSteersGiftsTowardChosenSeries() {
        var world = IsleWorldState()
        world.wishSeries = IsleSeries.yukemuri.rawValue
        func pick(_ roll: Int, _ granted: Bool) -> IsleBuildingDefinition {
            IsleDropEngine.pickBuildingDefinition(
                world: world, focusMinutes: 25, streakDays: 0, studyRedirectCount: 0, totalCompletedSessions: 0, todaySessionCount: 0,
                at: Date(timeIntervalSince1970: 1_800_014_400), calendar: Self.utc, randomRoll: roll, wishGranted: granted
            )
        }
        for roll in [1, 30, 60, 95] { XCTAssertEqual(pick(roll, true).series, .yukemuri) }
        XCTAssertEqual(pick(100, true).rarity, .ed1Common, "抽到的稀有度不能因為心願變差或變好")
        XCTAssertTrue((0..<60).contains { pick($0 % 100 + 1, false).series != .yukemuri })
        // 收齊之後回到一般抽選
        world.discoveredKeys = Set(IsleSeries.yukemuri.entries.map(\.key))
        XCTAssertNotEqual(pick(100, true).series, .yukemuri)
        world.wishSeries = "not_a_series"
        XCTAssertFalse(pick(100, true).key.isEmpty)
    }

    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
}
