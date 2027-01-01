import SpriteKit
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

    private func withStore(_ buildings: [IsleBuildingInstance], known: Set<String> = [], _ body: (PhonebiaStore) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_evolution_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var state = PhonebiaState.seededDefault()
        state.isleWorld = IsleWorldState()
        state.isleWorld.buildings = buildings
        state.isleWorld.discoveredKeys = known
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

    func testPlaceFromWarehouseNeedsEnoughRoom() throws {
        let key = IsleBuildingCatalog.allEntries[0].key
        let big = IsleBuildingInstance(buildingKey: "blossom_keep", gridX: 2, gridY: 2, isInWarehouse: true)
        let full = IsleLand.home.tiles.map { IsleBuildingInstance(buildingKey: key, gridX: $0.x, gridY: $0.y) }
        try withStore(full + [big]) { store in
            XCTAssertFalse(store.placeFromWarehouse(id: big.id))
            store.moveBuildingToWarehouse(id: full[0].id)
            XCTAssertFalse(store.placeFromWarehouse(id: big.id), "一格放不下 2×2")
            XCTAssertTrue(store.placeFromWarehouse(id: full[0].id))
            for tile in [IsleTile(0, 0), IsleTile(1, 0), IsleTile(0, 1), IsleTile(1, 1)] {
                store.moveBuildingToWarehouse(id: full.first { $0.tile == tile }!.id)
            }
            XCTAssertTrue(store.placeFromWarehouse(id: big.id))
            XCTAssertEqual(Set(store.state.isleWorld.buildings.first { $0.id == big.id }!.cells).count, 4)
        }
    }

    func testStoreExpandsRotatesWishesAndPersists() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_expand_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var state = PhonebiaState.seededDefault()
        state.isleWorld = IsleDropEngine.seededShowcaseWorld()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(state).write(to: url)

        let store = PhonebiaStore(fileURL: url)
        let plate = IsleExpansion.offers(in: store.state.isleWorld)[0], left = IslePlot(-1, 0)
        XCTAssertTrue(store.expandIsland(at: left, plate: plate, turn: 2))
        let id = store.state.isleWorld.buildings[0].id, target = IsleLand(left, plate, turn: 2).tiles[0]
        XCTAssertNotNil(store.placeBuilding(id: id, at: target))
        XCTAssertTrue(store.rotateBuilding(id: id))
        store.setWishSeries(.galaxy)

        let reopened = PhonebiaStore(fileURL: url).state.isleWorld
        XCTAssertEqual(reopened.lands, [.home, IsleLand(left, plate, turn: 2)])
        XCTAssertEqual(reopened.buildings[0].tile, store.state.isleWorld.buildings[0].tile)
        XCTAssertEqual(reopened.buildings[0].turn, 1)
        XCTAssertEqual(reopened.wishSeries, "galaxy")
    }

    func testRevealAnnouncesFinishedSeries() throws {
        let entries = IsleSeries.hanami.entries
        let last = gift(entries.last!.key)
        try withStore([last]) { store in
            XCTAssertEqual(store.unboxForReveal(id: last.id)?.completesSeries, false)
        }
        try withStore([last], known: Set(entries.dropLast().map(\.key))) { store in
            XCTAssertEqual(store.unboxForReveal(id: last.id)?.completesSeries, true)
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

    /// 多格建築、四個方向的圖都要裝得下。
    func testTurnedBuildingsFitTheirFrames() throws {
        let picks = IsleFootprint.allCases.compactMap { size in
            IsleBuildingCatalog.allEntries.last { $0.footprint == size }
        }
        for def in picks {
            for turn in 0..<4 {
                let item = IsleBuildingInstance(buildingKey: def.key, gridX: 0, gridY: 0, turn: turn)
                let frame = IsleMiniatureCache.frame(for: item)
                let bitmap = IsleMiniatureRenderer.render(
                    IsleBlueprints.model(for: item, time: .day).triangles(), time: .day, frame: frame, scale: 1,
                    footprint: def.footprint.cells(turn: turn)
                )
                let bounds = try XCTUnwrap(IsleMiniatureRenderer.Bitmap.contentBounds(of: [bitmap]), def.key)
                XCTAssertTrue(bounds.x > 0 && bounds.y > 0, "\(def.key) 被裁掉")
                XCTAssertTrue(bounds.x + bounds.width < bitmap.width && bounds.y + bounds.height < bitmap.height, "\(def.key) 被裁掉")
                let still = try XCTUnwrap(IsleMiniatureCache.shared.still(for: item, time: .day))
                XCTAssertEqual(still.size.width, CGFloat(frame.width), accuracy: 1)
            }
        }
    }

    func testSnapshotCoversWholeIslandWithoutHugeImage() throws {
        let lands = [IsleLand.home, IsleLand(IslePlot(1, 0), .sakuraLane), IsleLand(IslePlot(0, 1), .brook)]
        let demo = IsleDropEngine.seededShowcaseWorld().buildings
        let one = try XCTUnwrap(IsleMiniatureCache.shared.islandSnapshot(buildings: [], time: .day))
        let all = try XCTUnwrap(IsleMiniatureCache.shared.islandSnapshot(buildings: demo, lands: lands, time: .day))
        XCTAssertGreaterThan(all.size.width, one.size.width * 1.4)
        XCTAssertLessThan(all.size.width * all.scale, 2600)
    }

    func testAnimatedBuildingsLoopWithinMemoryBudget() {
        for seconds in [0.5, 2, 6, 30] {
            for palindrome in [true, false] {
                let count = IsleMiniatureCache.frameCount(loopSeconds: seconds, palindrome: palindrome)
                XCTAssertTrue((2...48).contains(count), "\(seconds)s \(palindrome)")
            }
        }
    }

    /// 高台畫得比較高，點在上面要選到高台那格，不是後面的平地。
    func testIsoTilesRoundTripOnEveryPlate() {
        for plate in IslePlate.allCases {
            let map = IsleGroundMap([.home, IsleLand(IslePlot(1, 0), plate)])
            for tile in IsleLand(IslePlot(1, 0), plate).tiles {
                let point = ChronoIsle25DScene.isoPoint(tile, level: map.level(tile))
                XCTAssertEqual(ChronoIsle25DScene.tile(at: point, ground: map), tile, plate.title)
            }
        }
        XCTAssertNil(ChronoIsle25DScene.tile(at: CGPoint(x: 2000, y: 0), ground: IsleGroundMap([.home])))
    }

    func testTapPicksFrontBuildingAndMissesEmptySky() {
        let key = IsleBuildingCatalog.allEntries[0].key
        let back = IsleBuildingInstance(buildingKey: key, gridX: 1, gridY: 1)
        let front = IsleBuildingInstance(buildingKey: key, gridX: 3, gridY: 3)
        let foot = ChronoIsle25DScene.isoPoint(IsleTile(3, 3))
        let hit = CGPoint(x: foot.x, y: foot.y + 8)
        XCTAssertEqual(ChronoIsle25DScene.building(at: hit, in: [front, back], lands: [.home], time: .day), front.id)
        XCTAssertNil(ChronoIsle25DScene.building(at: CGPoint(x: 900, y: 900), in: [front, back], lands: [.home], time: .day))
    }

    /// 真的把兩種場景搭起來更新幾輪：切換時段、搬動、旋轉、擴建都不能當掉或留下多餘的節點。
    func testSceneSurvivesEditingAndExpansion() {
        var world = IsleDropEngine.seededShowcaseWorld()
        let scene = ChronoIsle25DScene(size: CGSize(width: 390, height: 700))
        let view = SKView(frame: CGRect(x: 0, y: 0, width: 390, height: 700))
        view.presentScene(scene)
        func show(_ time: ResolvedTimeOfDay, carrying: UUID? = nil) {
            scene.configure(IsleStage(world: world, timeOfDay: time, focus: .plot(.home), carryingID: carrying, hints: carrying == nil ? [:] : [IsleTile(1, 2): .clear]))
        }
        show(.day)
        IsleDropEngine.rotate(id: world.buildings[7].id, in: &world)
        IsleDropEngine.place(id: world.buildings[2].id, at: IsleTile(1, 2), in: &world)
        show(.day, carrying: world.buildings[0].id)
        world.lands.append(IsleLand(IslePlot(1, 0), .terraces))
        show(.night)
        IsleDropEngine.moveToWarehouse(id: world.buildings[0].id, in: &world)
        show(.night)
        let names = Set(world.buildings.map { "building_\($0.id.uuidString)" })
        var found: [String] = []
        scene.enumerateChildNodes(withName: "//building_*") { node, _ in found.append(node.name ?? "") }
        XCTAssertEqual(Set(found), names.subtracting(["building_\(world.buildings[0].id.uuidString)"]))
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
