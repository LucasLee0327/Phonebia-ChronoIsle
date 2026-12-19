import XCTest
@testable import ChronoIsle

@MainActor
final class CostAndRedirectTests: XCTestCase {
    func testCSVImportSupportsRFC4180Quotes() throws {
        let csv = "\"心臟衰竭, HFrEF\",\"EF <= 40%\n需使用 GDMT 四大藥物\"\n\"COPD\",\"FEV1/FVC < 0.70\""
        let res = try FlashcardImporter.parseCSVData(Data(csv.utf8), deckName: "內科")
        XCTAssertEqual(res.cards.count, 2)
        XCTAssertEqual(res.cards[0].front, "心臟衰竭, HFrEF")
        XCTAssertTrue(res.cards[0].back.contains("GDMT"))
    }

    func testMarkdownImportSupportsDoubleColon() throws {
        let md = "QT延長 :: Torsades de Pointes\n高血鉀 >> 尖高 T 波"
        let res = try FlashcardImporter.parseMarkdown(md)
        XCTAssertEqual(res.cards.count, 2)
        XCTAssertEqual(res.cards[1].back, "尖高 T 波")
    }

    func testLearningRedirectAntiCheeseAndRuinRepair() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("chronoisle_redirect_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        store.loadShowcaseIslandIfEmptyForCIScreenshot()
        _ = store.ruinLatestBuildingFromBreach()
        XCTAssertEqual(store.state.isleWorld.ruinedBuildings.count, 1)

        let target = LearningRedirectTarget(name: "Anki", urlScheme: "anki://", symbolName: "rectangle.stack", isEnabled: true)
        let leftAt = Date().addingTimeInterval(-60)
        store.setPendingRedirectClaim(RedirectPendingClaim(targetName: target.name, urlScheme: target.urlScheme, leftAt: leftAt, fromL3Breach: true))

        // Too short (< 180s) -> does NOT repair ruin
        let shortOutcome = LearningRedirectService.shared.evaluateReturnOnActive(store: store, now: Date())
        if case .tooShort = shortOutcome {
            XCTAssertEqual(store.state.isleWorld.ruinedBuildings.count, 1)
        } else {
            XCTFail("Expected .tooShort outcome")
        }

        // Valid stay (>= 180s) -> repairs ruin AND grants double bonus!
        let longLeftAt = Date().addingTimeInterval(-210)
        store.setPendingRedirectClaim(RedirectPendingClaim(targetName: target.name, urlScheme: target.urlScheme, leftAt: longLeftAt, fromL3Breach: true))
        let okOutcome = LearningRedirectService.shared.evaluateReturnOnActive(store: store, now: Date())
        if case .grantedDoubleBonus(_, _, let repaired) = okOutcome {
            XCTAssertTrue(repaired)
            XCTAssertEqual(store.state.isleWorld.ruinedBuildings.count, 0)
        } else {
            XCTFail("Expected .grantedDoubleBonus outcome")
        }
    }
}
