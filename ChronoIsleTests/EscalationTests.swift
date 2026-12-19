import XCTest
@testable import ChronoIsle

final class EscalationTests: XCTestCase {
    func testRegisterBreachEscalatesAndAppliesNightBonus() {
        let cal = Calendar(identifier: .gregorian)
        let night = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 2, minute: 0))!
        let r1 = EscalationEngine.registerBreach(state: EscalationState(), at: night, l4OptInEnabled: true)
        XCTAssertGreaterThanOrEqual(r1.effectiveLevel, 2)

        let r2 = EscalationEngine.registerBreach(state: r1.updatedState, at: night.addingTimeInterval(120), l4OptInEnabled: true)
        XCTAssertGreaterThanOrEqual(r2.effectiveLevel, r1.effectiveLevel)
    }

    func testEscalationDecaysAfter60Minutes() {
        let base = Date()
        let state = EscalationState(currentLevel: 3, lastBreachAt: base, lastLevelDecayAt: base)
        let decayed = EscalationEngine.applyingDecay(to: state, at: base.addingTimeInterval(65 * 60))
        XCTAssertEqual(decayed.currentLevel, 2)
    }

    func testAdaptiveHighRiskHourBonus() {
        let cal = Calendar(identifier: .gregorian)
        let base = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 15, minute: 10))!
        let appID = UUID()
        let events = (0..<5).map { idx in
            BreachEvent(
                appID: appID, appName: "IG",
                triggeredAt: base.addingTimeInterval(Double(-idx * 60)),
                ruleTitle: "專注", outcome: .escalatedToEmergency
            )
        }
        XCTAssertEqual(
            AdaptiveInterventionEngine.adaptiveHourBonus(for: base, history: events, enabled: true, calendar: cal),
            1
        )
    }
}
