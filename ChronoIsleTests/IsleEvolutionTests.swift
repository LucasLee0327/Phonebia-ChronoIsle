import XCTest
@testable import ChronoIsle

/// 建築圖鑑、掉落規則與程式美術。
@MainActor
final class IsleEvolutionTests: XCTestCase {
    private let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func noon() -> Date { utc.date(from: DateComponents(year: 2026, month: 9, day: 16, hour: 12))! }

    private func gift(_ key: String) -> IsleBuildingInstance {
        IsleBuildingInstance(buildingKey: key, gridX: 0, gridY: 0, isGiftBox: true)
    }

    private func pick(_ world: IsleWorldState, focus: Int = 25, roll: Int? = nil) -> IsleBuildingDefinition {
        IsleDropEngine.pickBuildingDefinition(
            world: world, focusMinutes: focus, streakDays: 0, studyRedirectCount: 0,
            totalCompletedSessions: 0, todaySessionCount: 0, at: noon(), calendar: utc, randomRoll: roll
        )
    }

    // MARK: - 圖鑑

    func testCatalogHas42UniqueBuildingsAndUsesEveryArchetype() {
        let entries = IsleBuildingCatalog.allEntries
        XCTAssertEqual(entries.count, 42)
        XCTAssertEqual(Set(entries.map(\.key)).count, 42)
        XCTAssertEqual(Set(entries.map(\.name)).count, 42)
        XCTAssertEqual(Set(entries.map(\.archetype)), Set(BuildingArchetype.allCases))
        XCTAssertFalse(entries.contains { $0.unlockHint.isEmpty })
    }

    // MARK: - 掉落

    func testUndiscoveredEasterEggsNeverDropFromRandomPool() {
        let world = IsleWorldState()
        for i in 0..<400 {
            let def = pick(world, roll: i % 100 + 1)
            XCTAssertTrue(!def.isConditionalEasterEgg || def.canDropRandomly, def.key)
        }
    }

    func testPityCountsUnopenedGifts() {
        let common = IsleBuildingCatalog.allEntries.first { $0.rarity == .ed1Common }!
        let wonder = IsleBuildingCatalog.allEntries.first { $0.rarity == .ed4Wonder }!
        var world = IsleWorldState()
        world.pityCounter = 7
        world.buildings = [gift(wonder.key)]
        XCTAssertEqual(IsleDropEngine.effectivePityCounter(in: world), 0, "保底已兌現在未拆的箱子裡，不能再送一次")
        world.pityCounter = 5
        world.buildings = [gift(common.key), gift(common.key)]
        XCTAssertEqual(IsleDropEngine.effectivePityCounter(in: world), 7)
    }

    func testNinetyMinuteSessionUnlocksTramOnlyOnce() {
        var world = IsleWorldState()
        XCTAssertEqual(pick(world, focus: 90).key, "night_express_tram")
        world.buildings = [gift("night_express_tram")]
        XCTAssertNotEqual(pick(world, focus: 90, roll: 100).key, "night_express_tram")
    }

    // MARK: - 倉庫、開箱、示範島

    private func withStore(_ buildings: [IsleBuildingInstance], _ body: (PhonebiaStore) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_evolution_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var state = PhonebiaState.seededDefault()
        state.isleWorld = IsleWorldState()
        state.isleWorld.buildings = buildings
        state.completedFocusReels = []
        state.breachHistory = []
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(state).write(to: url)
        try body(PhonebiaStore(fileURL: url))
    }

    func testRevealFlagsOnlyFirstDiscoveryAsNew() throws {
        let key = IsleBuildingCatalog.allEntries[0].key
        let first = gift(key), second = gift(key)
        try withStore([first, second]) { store in
            XCTAssertEqual(store.unboxForReveal(id: first.id)?.isNewDiscovery, true)
            XCTAssertEqual(store.unboxForReveal(id: second.id)?.isNewDiscovery, false)
            XCTAssertNil(store.unboxForReveal(id: first.id))
        }
    }

    func testPlaceFromWarehouseNeedsAnEmptyTile() throws {
        let key = IsleBuildingCatalog.allEntries[0].key
        let stored = IsleBuildingInstance(buildingKey: key, gridX: 2, gridY: 2, isInWarehouse: true)
        let full = (0..<25).map { IsleBuildingInstance(buildingKey: key, gridX: $0 % 5, gridY: $0 / 5) }
        try withStore(full + [stored]) { store in
            XCTAssertFalse(store.placeFromWarehouse(id: stored.id))
            store.moveBuildingToWarehouse(id: full[0].id)
            XCTAssertTrue(store.placeFromWarehouse(id: stored.id))
            let placed = store.state.isleWorld.buildings.first { $0.id == stored.id }
            XCTAssertEqual(placed?.gridX, 0)
            XCTAssertEqual(placed?.gridY, 0)
            XCTAssertEqual(placed?.isInWarehouse, false)
        }
    }

    func testShowcaseIslandDoesNotInventHistory() throws {
        try withStore([]) { store in
            XCTAssertTrue(store.loadShowcaseIsland())
            XCTAssertFalse(store.state.isleWorld.buildings.isEmpty)
            XCTAssertTrue(store.state.completedFocusReels.isEmpty)
            XCTAssertTrue(store.state.breachHistory.isEmpty)
            XCTAssertFalse(store.loadShowcaseIsland(), "已經有建築時不能蓋掉")
        }
    }

    // MARK: - 美術

    func testEveryBuildingFitsItsTileAndFrame() throws {
        let frame = IsleMiniatureRenderer.Frame.building
        for def in IsleBuildingCatalog.allEntries {
            let triangles = IsleBlueprints.model(for: def, time: .day).triangles()
            XCTAssertGreaterThan(triangles.count, 60, def.key)
            let bitmap = IsleMiniatureRenderer.render(triangles, time: .day, scale: 1)
            let bounds = try XCTUnwrap(IsleMiniatureRenderer.Bitmap.contentBounds(of: [bitmap]), def.key)
            XCTAssertGreaterThan(bounds.y, 0, "\(def.key) 頂部被裁掉")
            XCTAssertGreaterThan(bounds.x, 0, "\(def.key) 左側被裁掉")
            XCTAssertLessThan(bounds.x + bounds.width, Int(frame.width), "\(def.key) 右側被裁掉")
        }
    }

    func testAnimatedBuildingsLoopWithinMemoryBudget() {
        for seconds in [0.5, 2, 6, 30] {
            for palindrome in [true, false] {
                let count = IsleMiniatureCache.frameCount(loopSeconds: seconds, palindrome: palindrome)
                XCTAssertTrue((2...48).contains(count), "\(seconds)s \(palindrome)")
            }
        }
    }

    func testIsoTilesRoundTripAndRejectOffIslandTaps() {
        for gx in 0..<5 {
            for gy in 0..<5 {
                let tile = IsleTile(gx, gy)
                XCTAssertEqual(ChronoIsle25DScene.tile(at: ChronoIsle25DScene.isoPoint(tile)), tile)
            }
        }
        XCTAssertNil(ChronoIsle25DScene.tile(at: CGPoint(x: 2000, y: 0)))
    }

    func testTapPicksFrontBuildingAndMissesEmptySky() {
        let key = IsleBuildingCatalog.allEntries[0].key
        let back = IsleBuildingInstance(buildingKey: key, gridX: 1, gridY: 1)
        let front = IsleBuildingInstance(buildingKey: key, gridX: 3, gridY: 3)
        let foot = ChronoIsle25DScene.isoPoint(IsleTile(3, 3))
        let hit = CGPoint(x: foot.x, y: foot.y + 8)
        XCTAssertEqual(ChronoIsle25DScene.building(at: hit, in: [front, back], time: .day), front.id)
        XCTAssertNil(ChronoIsle25DScene.building(at: CGPoint(x: 900, y: 900), in: [front, back], time: .day))
    }

    /// 首頁滿版後畫面是直的，天空要照比例畫，月亮才不會被拉長。
    @MainActor
    func testBackdropFollowsViewAspect() {
        let tall = IsleSkyPainter.backdrop(for: .night, filling: CGSize(width: 402, height: 874)).size
        XCTAssertEqual(tall.height / tall.width, 874.0 / 402.0, accuracy: 0.01)
        let wide = IsleSkyPainter.backdrop(for: .day, filling: CGSize(width: 370, height: 320)).size
        XCTAssertEqual(wide.height / wide.width, 320.0 / 370.0, accuracy: 0.01)
        XCTAssertGreaterThan(IsleSkyPainter.backdrop(for: .dusk, filling: .zero).size.height, 0)
    }
}
