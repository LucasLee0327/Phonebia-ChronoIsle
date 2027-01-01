import XCTest
@testable import ChronoIsle

@MainActor
final class IsleWorldTests: XCTestCase {
    func testCameraElevationStrictlyClampedAboveIsland() {
        XCTAssertEqual(IsleCameraMath.clampedElevationDegrees(-30), IsleCameraMath.minElevationDegrees)
        XCTAssertEqual(IsleCameraMath.clampedElevationDegrees(0), IsleCameraMath.minElevationDegrees)
        XCTAssertEqual(IsleCameraMath.clampedElevationDegrees(90), IsleCameraMath.maxElevationDegrees)

        for azim in stride(from: Float(0), through: Float(360), by: Float(45)) {
            for elev in [Float(-45), Float(0), Float(15), Float(38), Float(62), Float(89)] {
                let p = IsleCameraMath.orbitPosition(azimuthDegrees: azim, elevationDegrees: elev, distance: 8.4, targetY: 0.35)
                XCTAssertGreaterThan(p.y, 0.35, "Camera MUST stay strictly above the island at elev=\(elev)")
            }
        }
    }

    func testGiftsFillTheIslandThenOverflowToWarehouse() {
        var world = IsleWorldState()
        for i in 0..<60 {
            IsleDropEngine.spawnGiftBox(
                into: &world, title: "工程 \(i)", focusMinutes: 25,
                streakDays: 1, studyRedirectCount: 0, totalCompletedSessions: i, todaySessionCount: 1
            )
        }
        XCTAssertEqual(world.buildings.count, 60)
        XCTAssertGreaterThan(world.usedTiles, world.capacity - 4, "剩下的零星空格放不下才進倉庫")
        XCTAssertFalse(world.warehouseBuildings.isEmpty)
        let cells = world.placedBuildings.flatMap(\.cells)
        XCTAssertEqual(Set(cells).count, cells.count)
    }

    func testRarityPityGuarantee() {
        let odds = IsleDropEngine.rarityOdds(focusMinutes: 25, streakDays: 0, pityCounter: IsleDropEngine.pityGuaranteeThreshold)
        XCTAssertTrue(odds.pityActive)
        XCTAssertEqual(odds.ed4Percent, 100)
        XCTAssertEqual(
            IsleDropEngine.rollRarity(focusMinutes: 25, streakDays: 0, pityCounter: IsleDropEngine.pityGuaranteeThreshold, randomPercent: 100),
            .ed4Wonder
        )
    }

    func testConditionalMidnightRamenEgg() {
        let world = IsleWorldState()
        var comps = DateComponents(year: 2026, month: 12, day: 20, hour: 1, minute: 30)
        let cal = Calendar(identifier: .gregorian)
        let date = cal.date(from: comps)!
        comps.hour = 1
        let def = IsleDropEngine.pickBuildingDefinition(
            world: world, focusMinutes: 25, streakDays: 1, studyRedirectCount: 0,
            totalCompletedSessions: 1, todaySessionCount: 1, at: date, calendar: cal
        )
        XCTAssertEqual(def.key, "midnight_ramen_stall")
    }

    func testRuinRepairAndMove() {
        var world = IsleDropEngine.seededShowcaseWorld()
        let initialIntact = world.intactBuildings.count
        let ruined = IsleDropEngine.ruinLatestIntactBuilding(in: &world)
        XCTAssertNotNil(ruined)
        XCTAssertEqual(world.ruinedBuildings.count, 1)
        XCTAssertEqual(world.intactBuildings.count, initialIntact - 1)

        // Move fails onto occupied tile
        XCTAssertFalse(IsleDropEngine.moveBuilding(id: ruined!.id, toX: 2, toY: 2, in: &world))
        // Move succeeds onto empty tile (1, 2)
        XCTAssertTrue(IsleDropEngine.moveBuilding(id: ruined!.id, toX: 1, toY: 2, in: &world))

        let repaired = IsleDropEngine.repairBuilding(id: ruined!.id, in: &world)
        XCTAssertNotNil(repaired)
        XCTAssertEqual(world.ruinedBuildings.count, 0)
        XCTAssertEqual(world.totalRuinsRepaired, 1)
    }
}
