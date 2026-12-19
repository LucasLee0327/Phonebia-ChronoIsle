import XCTest
@testable import ChronoIsle

@MainActor
final class FoundationTests: XCTestCase {
    func testAppGroupIdentifierIsolation() {
        XCTAssertEqual(AppGroupContainer.appGroupID, "group.com.phonebia.isle")
        XCTAssertEqual(AppGroupContainer.containerSubdirectory, "ChronoIsle")
    }

    func testBackgroundActionAbortsInGraceAndLowLevel() {
        let app = MonitoredApp(name: "Instagram", urlScheme: "instagram://")
        let l1 = ActiveBreachSession(
            id: UUID(), eventID: UUID(), app: app, ruleTitle: "深夜",
            warningHeadline: "提醒", warningBadge: "CALM", startedAt: Date(),
            isTestPreview: false, graceWindowSeconds: 0.8, escalationLevel: 1
        )
        XCTAssertEqual(AlarmCoordinator.evaluateBackgroundAction(session: l1, graceRemainingSeconds: 0.0), .abortInGraceOrLowLevel)

        let l3InGrace = ActiveBreachSession(
            id: UUID(), eventID: UUID(), app: app, ruleTitle: "深夜",
            warningHeadline: "警告", warningBadge: "WARN", startedAt: Date(),
            isTestPreview: false, graceWindowSeconds: 2.0, escalationLevel: 3
        )
        XCTAssertEqual(AlarmCoordinator.evaluateBackgroundAction(session: l3InGrace, graceRemainingSeconds: 1.2), .abortInGraceOrLowLevel)
        XCTAssertEqual(AlarmCoordinator.evaluateBackgroundAction(session: l3InGrace, graceRemainingSeconds: 0.0), .trackBackgroundLeave(requiredLeaveSeconds: 30.0))
    }

    func testLegacyStateDecodingBackwardCompatibility() throws {
        let json = """
        {
          "schemaVersion": 1,
          "monitoredApps": [],
          "schedules": []
        }
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PhonebiaState.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.isleWorld.rendererStyle, .sky3D)
        XCTAssertTrue(decoded.isleWorld.buildings.isEmpty)
        XCTAssertEqual(decoded.mayorProfile.defaultBuildMinutes, 25)
    }

    func testTrackedSessionSettlementClampsMaxDuration() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("chronoisle_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let app = MonitoredApp(name: "IG", urlScheme: "instagram://")
        let start = Date().addingTimeInterval(-7200)
        store.startTrackedSession(app: app, openedAt: start, intentPurpose: "回訊息", isEmergencyPass: true)
        let record = store.settleActiveTrackedSession(at: Date(), maxSeconds: 3600)
        XCTAssertNotNil(record)
        XCTAssertEqual(record?.durationSeconds, 3600)
    }
}
