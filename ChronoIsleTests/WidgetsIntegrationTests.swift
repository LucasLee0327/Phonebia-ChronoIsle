import XCTest
@testable import ChronoIsle

final class WidgetsIntegrationTests: XCTestCase {
    func testSnapshotRoundTripWithIslandMetrics() throws {
        let snap = WidgetSharedSnapshot(
            todayFocusMinutes: 75,
            todayFocusSessions: 3,
            todayBlockedCount: 4,
            todaySoberPercent: 97,
            enabledAppCount: 5,
            hasShortcutSetup: true,
            activeBuildTitle: "讀內科",
            islandBuildingCount: 10,
            islandRuinedCount: 1,
            islandGiftCount: 2
        )
        let data = try JSONEncoder().encode(snap)
        let decoded = try JSONDecoder().decode(WidgetSharedSnapshot.self, from: data)
        XCTAssertEqual(decoded.islandBuildingCount, 10)
        XCTAssertEqual(decoded.islandRuinedCount, 1)
        XCTAssertEqual(decoded.islandGiftCount, 2)
        XCTAssertEqual(decoded.todaySoberPercent, 97)
    }

    func testPendingCommandFreshness() {
        let suiteName = "chronoisle.widgettest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let fresh = PendingControlCommand(action: "startBuild", durationMinutes: 25, createdAt: Date())
        PendingControlCommand.write(fresh, defaults: defaults)
        let consumed = PendingControlCommand.consumeIfFresh(defaults: defaults)
        XCTAssertEqual(consumed?.action, "startBuild")
        XCTAssertNil(PendingControlCommand.consumeIfFresh(defaults: defaults))
    }
}
