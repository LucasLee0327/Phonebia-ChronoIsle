import XCTest
@testable import ChronoIsle

final class RuleEngineTests: XCTestCase {
    func testCrossMidnightScheduleBlocksInsideWindow() {
        let cal = Calendar(identifier: .gregorian)
        let app = MonitoredApp(name: "Instagram", urlScheme: "instagram://")
        let rule = ScheduleRule(
            title: "深夜戒嚴",
            startMinute: 23 * 60 + 30,
            endMinute: 7 * 60,
            weekdays: Weekday.allDays,
            appliesToAllApps: true,
            isEnabled: true
        )
        let state = PhonebiaState(monitoredApps: [app], schedules: [rule])

        let inside = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 1, minute: 15))!
        if case .blocked = RuleEngine.evaluate(appID: app.id, in: state, at: inside, calendar: cal) {
            // OK
        } else {
            XCTFail("Expected blocked at 01:15")
        }

        let outside = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 14, minute: 0))!
        if case .allowed = RuleEngine.evaluate(appID: app.id, in: state, at: outside, calendar: cal) {
            // OK
        } else {
            XCTFail("Expected allowed at 14:00")
        }
    }
}
