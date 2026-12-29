import XCTest
@testable import ChronoIsle

/// 擴建、擺設與視線分析。
@MainActor
final class IsleArchipelagoTests: XCTestCase {
    private let keys = IsleBuildingCatalog.allEntries.map(\.key)

    private func building(_ index: Int, _ tile: IsleTile, stored: Bool = false) -> IsleBuildingInstance {
        IsleBuildingInstance(buildingKey: keys[index % keys.count], gridX: tile.x, gridY: tile.y, isInWarehouse: stored)
    }

    private func fullWorld(_ count: Int, plots: [IslePlot] = [.home], seed: Int = 0) -> IsleWorldState {
        var world = IsleWorldState(plots: plots)
        for i in 0..<count {
            guard let tile = IsleDropEngine.nextEmptyTile(in: world) else { break }
            world.buildings.append(building(i * 17 + seed, tile))
        }
        return world
    }

    private func assertValid(_ world: IsleWorldState, file: StaticString = #filePath, line: UInt = #line) {
        let tiles = world.placedBuildings.map(\.tile)
        XCTAssertEqual(Set(tiles).count, tiles.count, "兩棟疊在同一格", file: file, line: line)
        XCTAssertTrue(tiles.allSatisfy(world.isLand), "建築飄在海上", file: file, line: line)
    }

    // MARK: - 舊資料

    func testOldSaveWithoutPlotsKeepsEveryBuildingInPlace() throws {
        let json = """
        {"rendererStyle":"sea25D","timeOfDayPreference":"auto","discoveredKeys":["harbor_lighthouse"],"pityCounter":3,
         "totalGiftsUnboxed":2,"totalRuinsRepaired":0,"totalBuildingsRuined":0,"buildings":[
          {"id":"11111111-1111-1111-1111-111111111111","buildingKey":"harbor_lighthouse","gridX":0,"gridY":4,"unlockedAt":"2026-01-02T03:04:05Z","earnedReason":"x","isGiftBox":false,"isRuined":true,"isInWarehouse":false},
          {"id":"22222222-2222-2222-2222-222222222222","buildingKey":"windmill_mill","gridX":2,"gridY":2,"unlockedAt":"2026-01-03T03:04:05Z","earnedReason":"y","isGiftBox":false,"isRuined":false,"isInWarehouse":true}]}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let world = try decoder.decode(IsleWorldState.self, from: Data(json.utf8))
        XCTAssertEqual(world.plots, [.home])
        XCTAssertEqual(world.buildings.count, 2)
        XCTAssertEqual(world.buildings[0].tile, IsleTile(0, 4))
        XCTAssertFalse(world.buildings[0].isInWarehouse)
        XCTAssertTrue(world.buildings[0].isRuined)
        XCTAssertTrue(world.buildings[1].isInWarehouse)
        XCTAssertEqual(world.pityCounter, 3)
    }

    func testPlotsSurviveRoundTripAndStrayBuildingsGoToWarehouse() throws {
        var world = fullWorld(30, plots: [.home, IslePlot(-1, 0)])
        world.buildings.append(building(1, IslePlot(1, 1).tile(2, 2)))
        let restored = try JSONDecoder().decode(IsleWorldState.self, from: JSONEncoder().encode(world))
        XCTAssertEqual(restored.plots, world.plots)
        XCTAssertEqual(restored.buildings.count, 31, "不能弄丟任何建築")
        XCTAssertEqual(restored.buildings.last?.isInWarehouse, true)
        assertValid(restored)
        // 重複、超出範圍或少了主島的資料要修正
        XCTAssertEqual(IsleWorldState(plots: [IslePlot(1, 0), IslePlot(1, 0), IslePlot(9, 9)]).plots, [.home, IslePlot(1, 0)])
    }

    // MARK: - 座標

    func testTileMathWorksOnNegativePlots() {
        for plot in [IslePlot.home, IslePlot(1, -1), IslePlot(-1, -1), IslePlot(-1, 1)] {
            XCTAssertEqual(plot.tiles.count, 25)
            for tile in plot.tiles {
                XCTAssertEqual(tile.plot, plot)
                XCTAssertTrue((0..<5).contains(tile.localX) && (0..<5).contains(tile.localY))
                for pitch in [IsleGeometry.skyPitch, IsleGeometry.seaPitch] {
                    let p = IsleGeometry.position(of: tile, pitch: pitch)
                    XCTAssertEqual(IsleGeometry.tile(atX: p.x, z: p.z, pitch: pitch, plots: [plot]), tile)
                    if plot != .home { XCTAssertNil(IsleGeometry.tile(atX: p.x, z: p.z, pitch: pitch, plots: [.home])) }
                }
                XCTAssertEqual(ChronoIsle25DScene.tile(at: ChronoIsle25DScene.isoPoint(tile), plots: [plot]), tile)
            }
        }
        // 兩座島中間的海
        XCTAssertNil(IsleGeometry.tile(atX: IsleGeometry.seaPitch / 2, z: 0, pitch: IsleGeometry.seaPitch, plots: [.home, IslePlot(1, 0)]))
    }

    func testBridgesConnectOnlyNeighbors() {
        let square = [IslePlot.home, IslePlot(1, 0), IslePlot(0, 1), IslePlot(1, 1)]
        XCTAssertEqual(IsleGeometry.bridges(between: square).count, 4)
        XCTAssertTrue(IsleGeometry.bridges(between: [.home]).isEmpty)
        XCTAssertTrue(IsleGeometry.bridges(between: [.home, IslePlot(1, 1)]).isEmpty)
    }

    // MARK: - 擴建

    func testExpansionUnlocksBeforeIslandFillsAndCapsAtNine() {
        var world = fullWorld(19)
        XCTAssertFalse(IsleExpansion.canExpand(world))
        XCTAssertFalse(IsleExpansion.expand(&world, at: IslePlot(1, 0)))
        world = fullWorld(20)
        XCTAssertTrue(IsleExpansion.canExpand(world))
        XCTAssertNotNil(IsleDropEngine.nextEmptyTile(in: world), "島滿之前就該能擴建")
        XCTAssertFalse(IsleExpansion.expand(&world, at: IslePlot(1, 1)), "只能接在隔壁")
        XCTAssertFalse(IsleExpansion.expand(&world, at: .home))
        XCTAssertTrue(IsleExpansion.expand(&world, at: IslePlot(1, 0)))
        XCTAssertEqual(world.capacity, 50)
        XCTAssertFalse(IsleExpansion.canExpand(world), "下一座要再收集 20 棟")

        world.totalGiftsUnboxed = 1000
        while let slot = IsleExpansion.openSlots(in: world).first { XCTAssertTrue(IsleExpansion.expand(&world, at: slot)) }
        XCTAssertEqual(world.plots.count, IsleExpansion.maxPlots)
        XCTAssertEqual(Set(world.plots).count, IsleExpansion.maxPlots)
        XCTAssertFalse(IsleExpansion.canExpand(world))
    }

    func testClearingBuildingsKeepsExpansionProgress() {
        var world = fullWorld(20)
        world.totalGiftsUnboxed = 20
        world.buildings = []
        XCTAssertTrue(IsleExpansion.canExpand(world))
        // 未拆的禮盒不算收集到
        var gifts = IsleWorldState()
        gifts.buildings = (0..<25).map { var b = building($0, IsleTile($0 % 5, $0 / 5)); b.isGiftBox = true; return b }
        XCTAssertEqual(IsleExpansion.collectedCount(in: gifts), 0)
    }

    func testNewGiftsLandOnNewestIslandThenOverflowToWarehouse() {
        var world = fullWorld(20)
        world.plots.append(IslePlot(0, -1))
        XCTAssertEqual(IsleDropEngine.nextEmptyTile(in: world)?.plot, IslePlot(0, -1))
        for i in 0..<31 {
            IsleDropEngine.spawnGiftBox(
                into: &world, title: "\(i)", focusMinutes: 25, streakDays: 0,
                studyRedirectCount: 0, totalCompletedSessions: 0, todaySessionCount: 0
            )
        }
        XCTAssertEqual(world.placedBuildings.count, 50)
        XCTAssertEqual(world.warehouseBuildings.count, 1)
        assertValid(world)
    }

    // MARK: - 擺設

    func testPlaceMovesSwapsAndReplaces() {
        let a = building(0, IsleTile(0, 0)), b = building(1, IsleTile(1, 0)), stored = building(2, IsleTile(0, 0), stored: true)
        var world = IsleWorldState(buildings: [a, b, stored])
        XCTAssertEqual(IsleDropEngine.place(id: a.id, at: IsleTile(4, 4), in: &world), .placed)
        XCTAssertEqual(IsleDropEngine.place(id: a.id, at: IsleTile(1, 0), in: &world), .swapped(b.id))
        XCTAssertEqual(world.building(at: IsleTile(4, 4))?.id, b.id)
        XCTAssertEqual(IsleDropEngine.place(id: stored.id, at: IsleTile(1, 0), in: &world), .replaced(a.id))
        XCTAssertEqual(world.warehouseBuildings.map(\.id), [a.id])
        XCTAssertNil(IsleDropEngine.place(id: b.id, at: IsleTile(5, 0), in: &world), "還沒開墾的地方不能放")
        XCTAssertNil(IsleDropEngine.place(id: UUID(), at: IsleTile(0, 0), in: &world))
        XCTAssertEqual(world.buildings.count, 3)
        assertValid(world)
    }

    func testUndoRestoresLayoutWithoutLosingNewArrivals() {
        var world = fullWorld(24)
        let before = IsleDropEngine.Layout(world)
        let moved = world.buildings[3]
        IsleDropEngine.moveToWarehouse(id: moved.id, in: &world)
        // 擺設途中剛好完工，新禮盒落在剛空出來的位置
        let arrival = building(9, moved.tile)
        world.buildings.append(arrival)
        IsleDropEngine.restore(before, in: &world)
        XCTAssertEqual(world.building(at: moved.tile)?.id, moved.id)
        XCTAssertEqual(world.buildings.count, 25)
        XCTAssertEqual(world.buildings.last?.isInWarehouse, false, "還有空格就不該進倉庫")
        assertValid(world)

        var packed = fullWorld(25)
        let full = IsleDropEngine.Layout(packed)
        IsleDropEngine.moveToWarehouse(id: packed.buildings[0].id, in: &packed)
        packed.buildings.append(building(9, packed.buildings[0].tile))
        IsleDropEngine.restore(full, in: &packed)
        XCTAssertEqual(packed.buildings.last?.isInWarehouse, true)
        assertValid(packed)
    }

    // MARK: - 視線

    func testTallFrontBuildingHidesShortOneBehind() throws {
        let tower = IsleBuildingInstance(buildingKey: "five_story_pagoda", gridX: 3, gridY: 3)
        let globe = IsleBuildingInstance(buildingKey: "snow_globe", gridX: 2, gridY: 2)
        let seen = IsleSightline.visibility(of: [tower, globe])
        XCTAssertEqual(seen[tower.id], 1)
        XCTAssertLessThan(try XCTUnwrap(seen[globe.id]), IsleSightline.comfortable)
        XCTAssertEqual(IsleSightline.hidden(in: [tower, globe]).map(\.id), [globe.id])

        // 前後對調就都看得到
        var world = IsleWorldState(buildings: [tower, globe])
        IsleDropEngine.place(id: tower.id, at: globe.tile, in: &world)
        XCTAssertTrue(IsleSightline.hidden(in: world.buildings).isEmpty)
    }

    func testHintsWarnOnlyWhereSomethingGetsHidden() {
        let tower = IsleBuildingInstance(buildingKey: "five_story_pagoda", gridX: 0, gridY: 0, isInWarehouse: true)
        let globe = IsleBuildingInstance(buildingKey: "snow_globe", gridX: 2, gridY: 2)
        let world = IsleWorldState(buildings: [tower, globe], plots: [.home, IslePlot(1, 0)])
        let hints = IsleSightline.hints(for: tower, in: world)
        XCTAssertEqual(hints.count, 49, "已有建築的格子不給提示")
        XCTAssertEqual(hints[IsleTile(3, 3)], .crowded)
        XCTAssertEqual(hints[IsleTile(1, 1)], .clear)
        XCTAssertTrue(IslePlot(1, 0).tiles.allSatisfy { hints[$0] == .clear }, "隔著海不會互相擋")
    }

    func testTidyMakesFullIslandReadableAndKeepsEverything() {
        for seed in [0, 11] {
            var world = fullWorld(25, seed: seed)
            let ids = Set(world.buildings.map(\.id))
            IsleDropEngine.tidy(.home, in: &world)
            XCTAssertEqual(Set(world.placedBuildings.map(\.id)), ids)
            assertValid(world)
            XCTAssertTrue(IsleSightline.hidden(in: world.buildings).isEmpty, "滿島也要每棟看得到")
            let settled = world
            IsleDropEngine.tidy(.home, in: &world)
            XCTAssertEqual(world, settled, "整理過再按一次不該一直變")
        }
    }

    func testTidyAllBalancesIslandsAndLeavesWarehouseAlone() {
        var world = fullWorld(25)
        world.plots += [IslePlot(1, 0), IslePlot(0, 1)]
        world.buildings.append(building(5, IsleTile(0, 0), stored: true))
        IsleDropEngine.tidyAll(in: &world)
        let counts = world.plots.map { world.buildings(on: $0).count }
        XCTAssertEqual(counts.reduce(0, +), 25)
        XCTAssertLessThanOrEqual(counts.max()! - counts.min()!, 1)
        XCTAssertEqual(world.warehouseBuildings.count, 1)
        assertValid(world)
        var empty = IsleWorldState()
        IsleDropEngine.tidyAll(in: &empty)
        XCTAssertTrue(empty.buildings.isEmpty)
    }

    // MARK: - 鏡頭與成品圖

    func testOverviewCameraBacksOffForMoreIslands() {
        let grid = (-1...1).flatMap { x in (-1...1).map { IslePlot(x, $0) } }
        let one = IsleGeometry.framing(.all, plots: [.home], pitch: IsleGeometry.skyPitch)
        XCTAssertEqual(IsleCameraMath.fittingDistance(reach: one.reach), IsleCameraMath.defaultDistance, accuracy: 0.01)
        let nine = IsleGeometry.framing(.all, plots: grid, pitch: IsleGeometry.skyPitch)
        XCTAssertGreaterThan(IsleCameraMath.fittingDistance(reach: nine.reach), 35)
        XCTAssertLessThan(IsleCameraMath.fittingDistance(reach: nine.reach, aspect: 0.6) * 1.15, 190, "不能超出鏡頭的最遠範圍")
        XCTAssertEqual(IsleWorldState().resolvedFocus(.plot(IslePlot(1, 0))), .plot(.home))
    }

    func testSnapshotCoversWholeArchipelagoWithoutHugeImage() throws {
        let world = fullWorld(6, plots: [.home, IslePlot(1, 0), IslePlot(0, 1)])
        let one = try XCTUnwrap(IsleMiniatureCache.shared.islandSnapshot(buildings: [], time: .day))
        let all = try XCTUnwrap(IsleMiniatureCache.shared.islandSnapshot(buildings: world.buildings, plots: world.plots, time: .day))
        XCTAssertGreaterThan(all.size.width, one.size.width * 1.8)
        XCTAssertLessThan(all.size.width * all.scale, 2600)
    }

    func testStoreExpandsPlacesAndPersists() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_archipelago_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var state = PhonebiaState.seededDefault()
        state.isleWorld = fullWorld(20)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(state).write(to: url)

        let store = PhonebiaStore(fileURL: url)
        XCTAssertTrue(store.expandIsland(at: IslePlot(-1, 0)))
        let id = store.state.isleWorld.buildings[0].id
        XCTAssertEqual(store.placeBuilding(id: id, at: IsleTile(-3, 2)), .placed)

        let reopened = PhonebiaStore(fileURL: url).state.isleWorld
        XCTAssertEqual(reopened.plots, [.home, IslePlot(-1, 0)])
        XCTAssertEqual(reopened.building(at: IsleTile(-3, 2))?.id, id)
        XCTAssertEqual(reopened.placeName(IsleTile(-3, 2)), "2 號島第 3 排第 3 格")
    }
}
