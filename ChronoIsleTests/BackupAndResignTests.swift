import Foundation
import XCTest
@testable import ChronoIsle

@MainActor
final class BackupAndResignTests: XCTestCase {
    func testExportAndImportBackupRoundTrip() throws {
        let sourceURL = try makeTempStateURL()
        let sourceStore = PhonebiaStore(fileURL: sourceURL)
        sourceStore.addMonitoredApp(MonitoredApp(name: "BackupSentinel", urlScheme: "sentinel://"))
        sourceStore.updateUserBirthYear(2007)

        let backupData = try sourceStore.exportBackupData()

        let destURL = try makeTempStateURL()
        let destStore = PhonebiaStore(fileURL: destURL)
        XCTAssertFalse(destStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertNil(destStore.state.mayorProfile.userBirthYear)

        try destStore.importBackupData(backupData)

        XCTAssertTrue(destStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertEqual(destStore.state.mayorProfile.userBirthYear, 2007)

        let reloadedStore = PhonebiaStore(fileURL: destURL)
        XCTAssertTrue(reloadedStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertEqual(reloadedStore.state.mayorProfile.userBirthYear, 2007)
    }

    func testImportLegacySchemaV1BackupMigratesToV3() throws {
        let destURL = try makeTempStateURL()
        let destStore = PhonebiaStore(fileURL: destURL)
        let legacyJSON = Data("""
        {
          "schemaVersion": 1,
          "monitoredApps": [],
          "schedules": []
        }
        """.utf8)

        try destStore.importBackupData(legacyJSON)

        XCTAssertEqual(destStore.state.schemaVersion, 3)
        XCTAssertEqual(destStore.state.isleWorld.rendererStyle, .sky3D)
    }

    func testImportInvalidBackupLeavesExistingStateUntouched() throws {
        let fileURL = try makeTempStateURL()
        let store = PhonebiaStore(fileURL: fileURL)
        store.addMonitoredApp(MonitoredApp(name: "OriginalApp"))
        let originalDiskBytes = try Data(contentsOf: fileURL)

        XCTAssertThrowsError(try store.importBackupData(Data("not json".utf8))) { error in
            XCTAssertEqual(error as? PhonebiaStore.StateBackupError, .invalidBackupFormat)
        }

        XCTAssertTrue(store.state.monitoredApps.contains { $0.name == "OriginalApp" })
        XCTAssertEqual(try Data(contentsOf: fileURL), originalDiskBytes)
    }

    func testResignReminderScheduleProducesThreeStagesAndSkipsPast() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let fullSchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(7 * 24 * 3600),
            now: now
        )
        XCTAssertEqual(fullSchedule.count, 3)
        XCTAssertEqual(fullSchedule.map(\.id), [
            "chronoisle.sidestore.resign.48h",
            "chronoisle.sidestore.resign.24h",
            "chronoisle.sidestore.resign.6h"
        ])
        XCTAssertEqual(fullSchedule.map(\.isTimeSensitive), [false, true, true])

        let nearExpirySchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(12 * 3600),
            now: now
        )
        XCTAssertEqual(nearExpirySchedule.count, 1)
        XCTAssertEqual(nearExpirySchedule.first?.id, "chronoisle.sidestore.resign.6h")
        XCTAssertEqual(nearExpirySchedule.first?.isTimeSensitive, true)

        let expiredSchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(-60),
            now: now
        )
        XCTAssertTrue(expiredSchedule.isEmpty)
    }

    func testAppGroupIdentifierResolverParsesSideloadlyRewrittenGroup() {
        let mockProfile = Data("""
        binary-header-bytes
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0">
        <dict>
            <key>Entitlements</key>
            <dict>
                <key>com.apple.security.application-groups</key>
                <array>
                    <string>group.com.phonebia.isle.TEAM123456</string>
                </array>
            </dict>
        </dict>
        </plist>
        binary-trailer-bytes
        """.utf8)

        let parsed = AppGroupIdentifierResolver.parseAppGroups(fromProvisioningData: mockProfile)
        XCTAssertEqual(parsed, ["group.com.phonebia.isle.TEAM123456"])
    }

    private func makeTempStateURL() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("backup_resign_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: dir)
        }
        return dir.appendingPathComponent("state_v1.json")
    }
}
