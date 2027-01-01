import XCTest
@testable import ChronoIsle

/// 板塊、擴建、擺設、旋轉與視線分析。
final class IsleArchipelagoTests: XCTestCase {
    private static let singles = IsleBuildingCatalog.allEntries.filter { $0.footprint == .single }.map(\.key)

    private func building(_ index: Int, _ tile: IsleTile, stored: Bool = false) -> IsleBuildingInstance {
        IsleBuildingInstance(buildingKey: Self.singles[index % Self.singles.count], gridX: tile.x, gridY: tile.y, isInWarehouse: stored)
    }

    private func sized(_ footprint: IsleFootprint, _ tile: IsleTile, turn: Int = 0, stored: Bool = false) -> IsleBuildingInstance {
        let key = IsleBuildingCatalog.allEntries.first { $0.footprint == footprint }!.key
        return IsleBuildingInstance(buildingKey: key, gridX: tile.x, gridY: tile.y, isInWarehouse: stored, turn: turn)
    }

    private func fullWorld(_ count: Int, lands: [IsleLand] = [.home], seed: Int = 0) -> IsleWorldState {
        var world = IsleWorldState(lands: lands)
        for i in 0..<count {
            guard let spot = IsleDropEngine.nextSpot(for: .single, in: world) else { break }
            world.buildings.append(building(i * 17 + seed, spot.tile))
        }
        return world
    }

    /// 大小不一的一群建築。
    private func mixedWorld(_ count: Int, lands: [IsleLand] = [.home]) -> IsleWorldState {
        let all = IsleBuildingCatalog.allEntries
        var world = IsleWorldState(lands: lands)
        for i in 0..<count {
            let def = all[(i * 53 + 11) % all.count]
            guard let spot = IsleDropEngine.nextSpot(for: def.footprint, in: world) else { continue }
            world.buildings.append(IsleBuildingInstance(buildingKey: def.key, gridX: spot.tile.x, gridY: spot.tile.y, turn: spot.turn))
        }
        return world
    }

    private func assertValid(_ world: IsleWorldState, file: StaticString = #filePath, line: UInt = #line) {
        let cells = world.placedBuildings.flatMap(\.cells), ground = world.ground
        XCTAssertEqual(Set(cells).count, cells.count, "兩棟疊在同一格", file: file, line: line)
        XCTAssertTrue(world.placedBuildings.allSatisfy { ground.accepts($0.cells) }, "建築壓到道路、水面或不同高度", file: file, line: line)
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
        XCTAssertEqual(world.lands, [.home])
        XCTAssertEqual(world.buildings.count, 2)
        XCTAssertEqual(world.buildings[0].tile, IsleTile(0, 4))
        XCTAssertEqual(world.buildings[0].turn, 0)
        XCTAssertFalse(world.buildings[0].isInWarehouse)
        XCTAssertTrue(world.buildings[0].isRuined)
        XCTAssertTrue(world.buildings[1].isInWarehouse)
        XCTAssertEqual(world.pityCounter, 3)
        XCTAssertNil(world.wishSeries)
    }

    /// 1.0.22 以前主島是 5×5，全部蓋滿的人更新後每一棟都要留在原位。
    func testFullOldHomeIslandIsUntouched() throws {
        let rows = (0..<25).map { i in
            #"{"id":"\#(UUID().uuidString)","buildingKey":"\#(IsleBuildingCatalog.allEntries[i].key)","gridX":\#(i % 5),"gridY":\#(i / 5),"isInWarehouse":false}"#
        }
        let world = try JSONDecoder().decode(IsleWorldState.self, from: Data("{\"buildings\":[\(rows.joined(separator: ","))]}".utf8))
        XCTAssertEqual(world.buildings.map(\.tile), (0..<25).map { IsleTile($0 % 5, $0 / 5) })
        XCTAssertTrue(world.warehouseBuildings.isEmpty)
        assertValid(world)
    }

    /// 舊版用形狀分島（愛心、月牙、環礁…）。換成新板塊後，一棟都不能少，也不能卡在樹上或水裡。
    func testOldShapedIslandsBecomePlatesWithoutLosingBuildings() throws {
        let shapes = ["heart", "crescent", "atoll", "boomerang", "terrace", "reef", "clover", "butterfly"]
        let around = (-1...1).flatMap { y in (-1...1).map { IslePlot($0, y) } }.filter { $0 != .home }
        let lands = [#"{"plot":{"x":0,"y":0},"shape":"square"}"#] + zip(around, shapes).map { plot, shape in
            #"{"plot":{"x":\#(plot.x),"y":\#(plot.y)},"shape":"\#(shape)"}"#
        }
        var spots: [IsleTile] = []
        for plot in [IslePlot.home] + around {
            for y in 0..<5 { for x in 0..<5 { spots.append(plot.tile(x, y)) } }
        }
        let rows = spots.enumerated().map { i, tile in
            #"{"id":"\#(UUID().uuidString)","buildingKey":"\#(IsleBuildingCatalog.allEntries[i % 42].key)","gridX":\#(tile.x),"gridY":\#(tile.y),"isInWarehouse":false}"#
        }
        let json = "{\"lands\":[\(lands.joined(separator: ","))],\"buildings\":[\(rows.joined(separator: ","))]}"
        let world = try JSONDecoder().decode(IsleWorldState.self, from: Data(json.utf8))
        XCTAssertEqual(world.plots, [.home] + around, "每座舊島都要留在原來的位置")
        XCTAssertEqual(world.buildings.count, 225)
        XCTAssertTrue(world.warehouseBuildings.isEmpty, "有空地就不該收進倉庫")
        XCTAssertEqual(Set(world.lands.map(\.plate)).count, 9, "不同形狀要換成不同板塊")
        assertValid(world)
    }

    func testPlatesSurviveRoundTripAndStrayBuildingsGetSettled() throws {
        var world = mixedWorld(14, lands: [.home, IsleLand(IslePlot(-1, 0), .brook, turn: 3)])
        world.wishSeries = "galaxy"
        world.offerSeed = 42
        world.buildings[0].turn = 2
        world.settle()
        let restored = try JSONDecoder().decode(IsleWorldState.self, from: JSONEncoder().encode(world))
        XCTAssertEqual(restored, world)

        world.buildings.append(building(1, IslePlot(3, 3).tile(2, 2)))
        let settled = try JSONDecoder().decode(IsleWorldState.self, from: JSONEncoder().encode(world))
        XCTAssertEqual(settled.buildings.count, world.buildings.count, "不能弄丟任何建築")
        assertValid(settled)
        // 重複、少了主島的資料要修正
        let right = IsleLand(IslePlot(1, 0), .oasis)
        XCTAssertEqual(IsleWorldState(lands: [right, right]).lands, [.home, right])
        // 較新版本才有的板塊不能讓整份紀錄讀不出來
        let future = Data(#"{"lands":[{"plot":{"x":1,"y":0},"plate":"volcano_9000","turn":7}]}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(IsleWorldState.self, from: future).plots, [.home, IslePlot(1, 0)])
    }

    // MARK: - 板塊

    func testTileMathWorksOnNegativePlots() {
        for plot in [IslePlot.home, IslePlot(1, -1), IslePlot(-3, -1), IslePlot(-1, 4)] {
            for tile in IsleLand(plot, .meadowForTests).allTiles {
                XCTAssertEqual(tile.plot, plot)
                XCTAssertEqual(plot.tile(tile.localX, tile.localY), tile)
                let p = IsleGeometry.position(of: tile)
                XCTAssertEqual(IsleGeometry.tile(atX: p.x + 0.3, z: p.z - 0.3), tile)
            }
        }
    }

    func testEveryPlateIsSquareRoomyAndUnique() {
        XCTAssertGreaterThanOrEqual(IslePlate.choices.count, 20)
        var plans: Set<String> = [], roomy: [IsleFootprint: Int] = [:]
        for plate in IslePlate.allCases {
            let land = IsleLand(.home, plate)
            XCTAssertEqual(land.allTiles.count, 49, plate.title)
            XCTAssertTrue(land.allTiles.allSatisfy { land.cell($0) != nil }, "\(plate.title) 少了格子")
            XCTAssertGreaterThanOrEqual(plate.capacity, 26, plate.title)
            XCTAssertLessThanOrEqual(plate.capacity, 42, "\(plate.title) 幾乎全是空地，沒有風景")
            XCTAssertTrue(plans.insert(plate.plan.rows.joined()).inserted, "\(plate.title) 和別塊重複")
            XCTAssertFalse(plate.blurb.isEmpty)
            // 中間有路、有河的板塊不一定放得下最長的，但一般大小都要有地方放
            let world = IsleWorldState(lands: [IsleLand(.home, .home), IsleLand(IslePlot(1, 0), plate)])
            for footprint in IsleFootprint.allCases {
                let fits = IsleDropEngine.nextSpot(for: footprint, in: world)?.tile.plot == IslePlot(1, 0)
                if footprint == .quad || footprint == .block { roomy[footprint, default: 0] += fits ? 1 : 0 } else {
                    XCTAssertTrue(fits, "\(plate.title) 放不下 \(footprint.title)")
                }
            }
        }
        XCTAssertTrue(roomy.values.allSatisfy { $0 >= 15 }, "\(roomy)")
        XCTAssertEqual(Set(IslePlate.allCases.map(\.title)).count, IslePlate.allCases.count)
        // 舊版 5×5 的主島範圍必須全部能蓋
        for y in 0..<5 { for x in 0..<5 { XCTAssertTrue(IsleLand.home.cell(IsleTile(x, y))!.ground.isBuildable) } }
    }

    func testTurningPlateRotatesItsPlan() {
        for plate in IslePlate.allCases {
            for turn in 0..<4 {
                for y in IslePlate.localRange {
                    for x in IslePlate.localRange {
                        // 每轉一次，(x, y) 的內容移到 (y, 4 - x)，和建築、3D 模型同方向
                        XCTAssertEqual(plate.cell(x, y, turn: turn)?.ground, plate.cell(y, 4 - x, turn: turn + 1)?.ground)
                        XCTAssertEqual(plate.cell(x, y, turn: turn)?.level, plate.cell(y, 4 - x, turn: turn + 1)?.level)
                    }
                }
            }
        }
    }

    /// 每一塊、每一個方向接上主島，都要能畫出來，而且畫面不會被裁到。
    func testEveryPlateDrawsInsideItsFrame() throws {
        let frame = IsleMiniatureRenderer.Frame(halfWidth: 306, above: 190, below: 180)
        for (index, plate) in IslePlate.allCases.enumerated() {
            let land = IsleLand(IslePlot(1, 0), plate, turn: index % 4)
            let terrain = IsleTerrain(land, in: IsleGroundMap([.home, land]), time: .day)
            let sea = terrain.model(.sea, tall: false)
            XCTAssertLessThan(sea.fixed.count, 60_000, plate.title)
            let bitmap = IsleMiniatureRenderer.render(sea.triangles(), time: .day, frame: frame, scale: 0.4, footprint: [], shadowDetail: 128)
            let bounds = try XCTUnwrap(IsleMiniatureRenderer.Bitmap.contentBounds(of: [bitmap]), plate.title)
            XCTAssertTrue(bounds.x > 0 && bounds.y > 0, "\(plate.title) 被裁到")
            XCTAssertTrue(bounds.x + bounds.width < bitmap.width && bounds.y + bounds.height < bitmap.height, "\(plate.title) 被裁到")
            XCTAssertGreaterThan(terrain.model(.sky, tall: true).fixed.count, 2_000, plate.title)
        }
    }

    // MARK: - 擴建

    func testFirstPlateComesEarlyAndOnlyNextToOwnedLand() {
        var world = fullWorld(7)
        world.offerSeed = 3
        let right = IslePlot(1, 0), offers = IsleExpansion.offers(in: world)
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(Set(offers.map(\.biome)).count, 3, "三個選項要看得出差別")
        XCTAssertFalse(IsleExpansion.expand(&world, at: right, plate: offers[0]), "還差一棟")
        world.buildings.append(building(50, IsleTile(5, 4)))
        XCTAssertTrue(IsleExpansion.canExpand(world))
        XCTAssertEqual(IsleExpansion.offers(in: world), offers, "重開幾次都要一樣，不能刷選項")
        XCTAssertFalse(IsleExpansion.expand(&world, at: IslePlot(1, 1), plate: offers[0]), "斜角不能接")
        XCTAssertFalse(IsleExpansion.expand(&world, at: .home, plate: offers[0]))
        let other = IslePlate.choices.first { !offers.contains($0) }!
        XCTAssertFalse(IsleExpansion.expand(&world, at: right, plate: other), "只能選這次的三塊")
        XCTAssertTrue(IsleExpansion.expand(&world, at: right, plate: offers[1], turn: 5))
        XCTAssertEqual(world.lands.last, IsleLand(right, offers[1], turn: 1))
        XCTAssertFalse(IsleExpansion.canExpand(world), "下一塊要再收集")
        XCTAssertEqual(IsleExpansion.remainingCount(in: world), 10)
        XCTAssertFalse(IsleExpansion.offers(in: world).contains(offers[1]), "用過的先不出現")
    }

    func testIslandGrowsPastThreeByThreeInAnyDirection() {
        var world = IsleWorldState()
        world.totalGiftsUnboxed = 10_000
        for step in 1...6 {
            XCTAssertTrue(IsleExpansion.expand(&world, at: IslePlot(step, 0), plate: IsleExpansion.offers(in: world)[0]))
        }
        while let slot = IsleExpansion.openSlots(in: world).first, IsleExpansion.canExpand(world) {
            XCTAssertTrue(IsleExpansion.expand(&world, at: slot, plate: IsleExpansion.offers(in: world)[0]))
        }
        XCTAssertEqual(Set(world.plots).count, IsleExpansion.maxPlots)
        XCTAssertTrue(IsleExpansion.isComplete(world))
        XCTAssertEqual(Set(world.lands.prefix(IslePlate.allCases.count).map(\.plate)).count, IslePlate.allCases.count, "全部用過一輪才重複")
    }

    /// 不管開出多大的建築，門檻都要在土地用完之前到。
    func testLandNeverRunsOutBeforeTheNextPlate() {
        let average = Double(IsleBuildingCatalog.allEntries.reduce(0) { $0 + $1.footprint.size }) / Double(IsleBuildingCatalog.allEntries.count)
        let land = Double(IslePlate.choices.reduce(0) { $0 + $1.capacity }) / Double(IslePlate.choices.count)
        for plates in 1..<IsleExpansion.maxPlots {
            let needed = Double(IsleExpansion.threshold(plates)) * average
            XCTAssertLessThan(needed, (Double(IslePlate.home.capacity) + Double(plates - 1) * land) * 0.9, "第 \(plates + 1) 塊來得太晚")
            XCTAssertGreaterThan(IsleExpansion.threshold(plates + 1), IsleExpansion.threshold(plates))
        }
    }

    func testFinishedSeriesGivesBonusPlate() {
        var world = IsleWorldState()
        XCTAssertFalse(IsleExpansion.canExpand(world))
        world.discoveredKeys = Set(IsleSeries.hanami.entries.map(\.key))
        XCTAssertTrue(IsleExpansion.canExpand(world))
        XCTAssertTrue(IsleExpansion.expand(&world, at: IslePlot(0, 1), plate: IsleExpansion.offers(in: world)[0]))
        XCTAssertEqual(IsleExpansion.requiredCount(in: world), 8, "獎勵板塊不能推遲原本的進度")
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

    func testNewGiftsLandOnNewestPlateThenOverflowToWarehouse() {
        var world = fullWorld(20)
        world.lands.append(IsleLand(IslePlot(0, -1), .terraces))
        XCTAssertEqual(IsleDropEngine.nextSpot(for: .single, in: world)?.tile.plot, IslePlot(0, -1))
        for i in 0..<80 {
            IsleDropEngine.spawnGiftBox(
                into: &world, title: "\(i)", focusMinutes: 25, streakDays: 0,
                studyRedirectCount: 0, totalCompletedSessions: 0, todaySessionCount: 0
            )
        }
        XCTAssertEqual(world.buildings.count, 100)
        XCTAssertFalse(world.warehouseBuildings.isEmpty)
        assertValid(world)
    }

    // MARK: - 擺設

    func testPlaceMovesSwapsAndReplaces() {
        let a = building(0, IsleTile(0, 0)), b = building(1, IsleTile(1, 0)), stored = building(2, IsleTile(0, 0), stored: true)
        var world = IsleWorldState(buildings: [a, b, stored])
        XCTAssertEqual(IsleDropEngine.place(id: a.id, at: IsleTile(4, 4), in: &world), .placed)
        XCTAssertEqual(IsleDropEngine.place(id: a.id, at: IsleTile(1, 0), in: &world), .swapped(b.id))
        XCTAssertEqual(world.building(at: IsleTile(4, 4))?.id, b.id)
        XCTAssertEqual(IsleDropEngine.place(id: stored.id, at: IsleTile(1, 0), in: &world), .replaced([a.id]))
        XCTAssertEqual(world.warehouseBuildings.map(\.id), [a.id])
        XCTAssertNil(IsleDropEngine.place(id: b.id, at: IsleTile(9, 0), in: &world), "還沒開墾的地方不能放")
        XCTAssertNil(IsleDropEngine.place(id: b.id, at: IsleTile(2, -1), in: &world), "道路上不能蓋")
        XCTAssertNil(IsleDropEngine.place(id: b.id, at: IsleTile(5, 0), in: &world), "水面上不能蓋")
        XCTAssertNil(IsleDropEngine.place(id: UUID(), at: IsleTile(0, 0), in: &world))
        XCTAssertEqual(world.buildings.count, 3)
        assertValid(world)
    }

    func testBigBuildingCoversTappedTileAndReturnsWhatItPushedAside() {
        let big = sized(.square, IsleTile(0, 0), stored: true)
        var world = IsleWorldState(buildings: [big, building(0, IsleTile(3, 3)), building(1, IsleTile(4, 4)), building(2, IsleTile(0, 4))])
        // 點最右下角那格：整棟往內縮，還是蓋得住點的地方
        XCTAssertEqual(IsleDropEngine.place(id: big.id, at: IsleTile(4, 0), in: &world), .placed)
        XCTAssertTrue(world.buildings[0].cells.contains(IsleTile(4, 0)))
        assertValid(world)
        let pushed = [world.buildings[1].id, world.buildings[2].id]
        var packed = fullWorld(40)
        packed.buildings.append(big)
        guard case .replaced(let ids)? = IsleDropEngine.place(id: big.id, at: IsleTile(2, 2), in: &packed) else { return XCTFail("應該換下四棟") }
        XCTAssertEqual(ids.count, 4)
        XCTAssertEqual(Set(packed.warehouseBuildings.map(\.id)), Set(ids))
        assertValid(packed)
        XCTAssertEqual(pushed.count, 2)
    }

    func testSameSizedBuildingsSwapExactly() {
        let along = sized(.trio, IsleTile(0, 0)), across = sized(.trio, IsleTile(4, 4), turn: 1)
        var world = IsleWorldState(buildings: [along, across])
        assertValid(world)
        XCTAssertEqual(IsleDropEngine.place(id: along.id, at: across.cells[1], in: &world), .swapped(across.id))
        XCTAssertEqual(Set(world.buildings[0].cells), Set(across.cells))
        XCTAssertEqual(Set(world.buildings[1].cells), Set(along.cells))
    }

    func testRotateCoversEveryFootprintAndComesFullCircle() {
        for footprint in IsleFootprint.allCases {
            var world = IsleWorldState(buildings: [sized(footprint, IsleTile(1, 2))])
            for step in 1...4 {
                XCTAssertTrue(IsleDropEngine.rotate(id: world.buildings[0].id, in: &world), "\(footprint.title)")
                XCTAssertEqual(world.buildings[0].turn, step % 4, footprint.title)
                XCTAssertEqual(world.buildings[0].cells.count, footprint.size)
                assertValid(world)
            }
        }
    }

    func testRotateInTightSpotNeverOverlaps() {
        // 兩旁都有建築的長條轉不過去，但一定可以原地掉頭
        var world = IsleWorldState(buildings: [sized(.quad, IsleTile(0, 2))])
        for x in 0..<6 {
            for y in [1, 3] where IsleLand.home.cell(IsleTile(x, y))!.ground.isBuildable { world.buildings.append(building(x * 7 + y, IsleTile(x, y))) }
        }
        let id = world.buildings[0].id
        XCTAssertTrue(IsleDropEngine.rotate(id: id, in: &world))
        XCTAssertEqual(world.buildings[0].turn, 2)
        assertValid(world)
        // 倉庫裡也能先轉好再放
        IsleDropEngine.moveToWarehouse(id: id, in: &world)
        XCTAssertTrue(IsleDropEngine.rotate(id: id, in: &world))
        XCTAssertEqual(world.buildings[0].turn, 3)
        XCTAssertFalse(IsleDropEngine.rotate(id: UUID(), in: &world))
    }

    func testBuildingsCannotStraddleHeights() {
        var checked = 0
        for plate in IslePlate.allCases {
            let land = IsleLand(.home, plate), map = IsleGroundMap([land])
            for tile in land.tiles {
                for next in tile.neighbors where map.isBuildable(next) && map.level(next) != map.level(tile) {
                    XCTAssertFalse(map.accepts([tile, next]), plate.title)
                    checked += 1
                }
            }
        }
        XCTAssertGreaterThan(checked, 20, "要有高低差的板塊才測得到")
    }

    func testUndoRestoresLayoutWithoutLosingNewArrivals() {
        var world = fullWorld(24)
        let before = IsleDropEngine.Layout(world)
        let moved = world.buildings[3]
        IsleDropEngine.rotate(id: world.buildings[5].id, in: &world)
        IsleDropEngine.moveToWarehouse(id: moved.id, in: &world)
        // 擺設途中剛好完工，新禮盒落在剛空出來的位置
        let arrival = building(9, moved.tile)
        world.buildings.append(arrival)
        IsleDropEngine.restore(before, in: &world)
        XCTAssertEqual(world.building(at: moved.tile)?.id, moved.id)
        XCTAssertEqual(world.buildings[5].turn, 0)
        XCTAssertEqual(world.buildings.count, 25)
        XCTAssertEqual(world.buildings.last?.isInWarehouse, false, "還有空格就不該進倉庫")
        assertValid(world)

        var packed = fullWorld(60)
        let full = IsleDropEngine.Layout(packed)
        IsleDropEngine.moveToWarehouse(id: packed.buildings[0].id, in: &packed)
        packed.buildings.append(building(9, packed.buildings[0].tile))
        IsleDropEngine.restore(full, in: &packed)
        XCTAssertEqual(packed.buildings.last?.isInWarehouse, true)
        assertValid(packed)
    }

    // MARK: - 前後順序

    /// 對每一對會重疊的建築，站在後面的一定先畫。大小混雜、有高台、跨板塊都要成立。
    func testDepthOrderPutsFrontBuildingsLast() {
        let world = mixedWorld(60, lands: [
            .home, IsleLand(IslePlot(1, 0), .terraces, turn: 1), IsleLand(IslePlot(0, 1), .twinHills), IsleLand(IslePlot(-1, 0), .oldTown, turn: 2),
        ])
        XCTAssertGreaterThan(Set(world.buildings.map(\.footprint)).count, 5)
        let order = IsleDepthOrder.order(buildings: world.buildings, lands: world.lands)
        var rank: [UUID: Int] = [:]
        for (index, piece) in order.enumerated() {
            if case .building(let id, let front) = piece, !front { rank[id] = index }
        }
        XCTAssertEqual(rank.count, world.buildings.count, "每棟都要畫到")
        let drawnFronts = order.filter { if case .building(_, true) = $0 { return true } else { return false } }
        XCTAssertEqual(drawnFronts.count, world.buildings.filter { $0.footprint == .corner }.count)
        for a in world.buildings where a.footprint != .corner {
            for b in world.buildings where b.footprint != .corner && a.id != b.id {
                let ax = a.cells.map(\.x), ay = a.cells.map(\.y), bx = b.cells.map(\.x), by = b.cells.map(\.y)
                let xOverlap = ax.min()! <= bx.max()! && bx.min()! <= ax.max()!
                let yOverlap = ay.min()! <= by.max()! && by.min()! <= ay.max()!
                // 同一排、同一欄，前後關係才是絕對的
                let behind = (xOverlap && ay.max()! < by.min()!) || (yOverlap && ax.max()! < bx.min()!)
                if behind { XCTAssertLessThan(rank[a.id]!, rank[b.id]!, "\(a.buildingKey) 應該在 \(b.buildingKey) 後面") }
            }
        }
    }

    // MARK: - 視線

    func testTallFrontBuildingHidesShortOneBehind() throws {
        let tower = IsleBuildingInstance(buildingKey: "five_story_pagoda", gridX: 3, gridY: 3)
        let globe = IsleBuildingInstance(buildingKey: "snow_globe", gridX: 2, gridY: 2)
        var world = IsleWorldState(buildings: [tower, globe])
        let seen = IsleSightline.visibility(of: world)
        XCTAssertEqual(seen[tower.id], 1)
        XCTAssertLessThan(try XCTUnwrap(seen[globe.id]), IsleSightline.comfortable)
        XCTAssertEqual(IsleSightline.hidden(in: world).map(\.id), [globe.id])
        // 前後對調就都看得到
        IsleDropEngine.place(id: tower.id, at: globe.tile, in: &world)
        XCTAssertTrue(IsleSightline.hidden(in: world).isEmpty)
    }

    func testHintsCoverEveryTappableTile() {
        let tower = IsleBuildingInstance(buildingKey: "five_story_pagoda", gridX: 0, gridY: 0, isInWarehouse: true)
        let globe = IsleBuildingInstance(buildingKey: "snow_globe", gridX: 2, gridY: 2)
        let world = IsleWorldState(buildings: [tower, globe], lands: [.home, IsleLand(IslePlot(1, 0), .mirrorLake)])
        let hints = IsleSightline.hints(for: tower, in: world)
        XCTAssertEqual(hints.count, world.capacity - 1, "已有建築的格子不給提示")
        XCTAssertEqual(hints[IsleTile(3, 3)], .crowded)
        XCTAssertEqual(hints[IsleTile(1, 1)], .clear)
        XCTAssertNil(hints[IsleTile(2, -1)], "路上不能蓋")
        // 大型建築的提示要和點下去的結果一致
        let big = sized(.square, IsleTile(0, 0), stored: true)
        var other = IsleWorldState(buildings: [big, globe])
        for tile in IsleSightline.hints(for: big, in: other).keys {
            other.buildings[0].isInWarehouse = true
            XCTAssertEqual(IsleDropEngine.place(id: big.id, at: tile, in: &other), .placed)
        }
    }

    func testTidyKeepsEverythingAndIsStable() {
        for start in [fullWorld(16), mixedWorld(12)] {
            var world = start
            let ids = Set(world.buildings.map(\.id)), before = IsleSightline.hidden(in: world).count
            IsleDropEngine.tidy(.home, in: &world)
            XCTAssertEqual(Set(world.placedBuildings.map(\.id)), ids)
            assertValid(world)
            XCTAssertLessThanOrEqual(IsleSightline.hidden(in: world).count, before)
            let settled = world
            IsleDropEngine.tidy(.home, in: &world)
            XCTAssertEqual(world, settled, "整理過再按一次不該一直變")
        }
    }

    func testTidyAllSpreadsBuildingsAndLeavesWarehouseAlone() {
        var world = fullWorld(25)
        world.lands += [IsleLand(IslePlot(1, 0), .mirrorLake), IsleLand(IslePlot(0, 1), .deepwood)]
        world.buildings.append(building(5, IsleTile(0, 0), stored: true))
        IsleDropEngine.tidyAll(in: &world)
        XCTAssertEqual(world.placedBuildings.count, 25)
        XCTAssertTrue(world.plots.allSatisfy { (5...12).contains(world.buildings(on: $0).count) }, "三塊要分得差不多")
        XCTAssertEqual(world.warehouseBuildings.count, 1)
        assertValid(world)
        var empty = IsleWorldState()
        IsleDropEngine.tidyAll(in: &empty)
        XCTAssertTrue(empty.buildings.isEmpty)
    }

    // MARK: - 鏡頭

    func testOverviewCameraBacksOffForMorePlates() {
        let one = IsleGeometry.framing(.all, plots: [.home])
        XCTAssertEqual(IsleCameraMath.fittingDistance(reach: one.reach), IsleCameraMath.defaultDistance, accuracy: 0.01)
        let grid = (-1...1).flatMap { x in (-1...1).map { IslePlot(x, $0) } }
        XCTAssertGreaterThan(IsleCameraMath.fittingDistance(reach: IsleGeometry.framing(.all, plots: grid).reach), 30)
        XCTAssertEqual(IsleWorldState().resolvedFocus(.plot(IslePlot(1, 0))), .plot(.home))
        XCTAssertEqual(IsleWorldState().placeName(IsleTile(-1, 2)), "初心原第 4 排第 1 格")
    }
}

private extension IslePlate {
    static let meadowForTests = IslePlate.crossroads
}
