import Foundation
import XCTest
@testable import ChronoIsle

@MainActor
final class PhonebiaStoreRecoveryTests: XCTestCase {
    /// Valid JSON, but `strictness` holds a value this version does not know.
    private let undecodableBytes = Data("""
    {
      "schemaVersion": 3,
      "monitoredApps": [{ "name": "KeepMe", "strictness": "fromFutureVersion" }]
    }
    """.utf8)

    func testMissingFileIsSeededAndWritten() throws {
        let fileURL = try makeStateURL()
        let store = PhonebiaStore(fileURL: fileURL)

        XCTAssertFalse(store.state.monitoredApps.isEmpty)
        XCTAssertEqual(try appNames(at: fileURL), store.state.monitoredApps.map(\.name))
        XCTAssertTrue(try backupContents(of: fileURL).isEmpty)
    }

    func testUndecodableFileIsBackedUpBeforeNewStateIsWritten() throws {
        let fileURL = try makeStateURL()
        try undecodableBytes.write(to: fileURL)

        let store = PhonebiaStore(fileURL: fileURL)
        XCTAssertEqual(try backupContents(of: fileURL), [undecodableBytes])

        store.addMonitoredApp(MonitoredApp(name: "AfterBackup"))
        XCTAssertTrue(try appNames(at: fileURL).contains("AfterBackup"))
        XCTAssertEqual(try backupContents(of: fileURL).count, 1)

        // A second failure must not replace the first backup.
        let secondBytes = Data("not json".utf8)
        try secondBytes.write(to: fileURL)
        _ = PhonebiaStore(fileURL: fileURL)
        let contents = try backupContents(of: fileURL)
        XCTAssertEqual(contents.count, 2)
        XCTAssertTrue(contents.contains(undecodableBytes))
        XCTAssertTrue(contents.contains(secondBytes))
    }

    func testUndecodableFileIsNotOverwrittenWhenBackupFails() throws {
        let fileURL = try makeStateURL()
        let store = PhonebiaStore(fileURL: fileURL)
        try undecodableBytes.write(to: fileURL)

        store.reloadFromDisk()
        XCTAssertEqual(try Data(contentsOf: fileURL), undecodableBytes)
        XCTAssertTrue(try backupContents(of: fileURL).isEmpty)

        // The backup cannot read the original, while the directory itself stays writable.
        try setPermissions(0o000, at: fileURL)
        store.addMonitoredApp(MonitoredApp(name: "Blocked"))
        XCTAssertNotNil(store.lastPersistError)
        try setPermissions(0o644, at: fileURL)
        XCTAssertEqual(try Data(contentsOf: fileURL), undecodableBytes)
        XCTAssertTrue(try backupContents(of: fileURL).isEmpty)

        store.addMonitoredApp(MonitoredApp(name: "AfterBackup"))
        XCTAssertNil(store.lastPersistError)
        XCTAssertEqual(try backupContents(of: fileURL), [undecodableBytes])
        XCTAssertTrue(try appNames(at: fileURL).contains("AfterBackup"))
    }

    func testUnreadableFileIsNeverOverwrittenAndRecoversAfterReload() throws {
        let fileURL = try makeStateURL()
        PhonebiaStore(fileURL: fileURL).addMonitoredApp(MonitoredApp(name: "KeepMe"))
        let originalBytes = try Data(contentsOf: fileURL)

        try setPermissions(0o000, at: fileURL)
        XCTAssertThrowsError(try Data(contentsOf: fileURL))
        let store = PhonebiaStore(fileURL: fileURL)
        XCTAssertFalse(store.state.monitoredApps.contains { $0.name == "KeepMe" })
        store.addMonitoredApp(MonitoredApp(name: "WhileBlocked"))
        store.reloadFromDisk()
        store.addMonitoredApp(MonitoredApp(name: "StillBlocked"))
        XCTAssertNotNil(store.lastPersistError)

        try setPermissions(0o644, at: fileURL)
        XCTAssertEqual(try Data(contentsOf: fileURL), originalBytes)
        // Readable again, but not loaded yet: still must not be overwritten.
        store.addMonitoredApp(MonitoredApp(name: "BeforeReload"))
        XCTAssertEqual(try Data(contentsOf: fileURL), originalBytes)
        XCTAssertTrue(try backupContents(of: fileURL).isEmpty)

        store.reloadFromDisk()
        XCTAssertTrue(store.state.monitoredApps.contains { $0.name == "KeepMe" })
        store.addMonitoredApp(MonitoredApp(name: "AfterRecovery"))
        XCTAssertNil(store.lastPersistError)
        let names = try appNames(at: fileURL)
        XCTAssertTrue(names.contains("KeepMe"))
        XCTAssertTrue(names.contains("AfterRecovery"))
    }

    func testFailedReloadKeepsLoadedStateAndLeavesFileUntouched() throws {
        let fileURL = try makeStateURL()
        let store = PhonebiaStore(fileURL: fileURL)
        store.addMonitoredApp(MonitoredApp(name: "KeepMe"))
        let originalBytes = try Data(contentsOf: fileURL)

        try setPermissions(0o000, at: fileURL)
        store.reloadFromDisk()
        try setPermissions(0o644, at: fileURL)
        XCTAssertEqual(try Data(contentsOf: fileURL), originalBytes)

        // Memory came from this file, so saving keeps the earlier records.
        store.addMonitoredApp(MonitoredApp(name: "AfterFailedReload"))
        let names = try appNames(at: fileURL)
        XCTAssertTrue(names.contains("KeepMe"))
        XCTAssertTrue(names.contains("AfterFailedReload"))
    }

    // MARK: - Helpers

    private func makeStateURL() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("store_recovery_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: dir)
        }
        return dir.appendingPathComponent("state_v1.json")
    }

    private func setPermissions(_ permissions: Int, at url: URL) throws {
        try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path)
    }

    private func backupContents(of fileURL: URL) throws -> [Data] {
        try FileManager.default
            .contentsOfDirectory(at: fileURL.deletingLastPathComponent(), includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("state_v1.corrupt-") }
            .map { try Data(contentsOf: $0) }
    }

    private func appNames(at url: URL) throws -> [String] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(PhonebiaState.self, from: Data(contentsOf: url)).monitoredApps.map(\.name)
    }
}
