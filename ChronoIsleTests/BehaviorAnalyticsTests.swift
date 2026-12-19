import XCTest
@testable import ChronoIsle

@MainActor
final class BehaviorAnalyticsTests: XCTestCase {
    func testYearInReviewAndHotspots() {
        let cal = Calendar(identifier: .gregorian)
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 15, minute: 0))!
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("chronoisle_analytics_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        store.loadShowcaseIslandIfEmptyForCIScreenshot(now: now)

        let review = BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now, calendar: cal)
        XCTAssertEqual(review.year, 2026)
        XCTAssertGreaterThan(review.discoveredBuildingCount, 0)
        XCTAssertEqual(review.totalCatalogCount, IsleBuildingCatalog.allEntries.count)
        XCTAssertNotNil(review.signatureBuilding)

        let funnel = BehaviorAnalyticsEngine.computeImpulseFunnel(in: store.state, at: now, calendar: cal)
        XCTAssertGreaterThan(funnel.totalTriggers, 0)
    }
}
