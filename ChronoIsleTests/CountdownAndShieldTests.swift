import SwiftUI
import UIKit
import WebKit
import XCTest
@testable import ChronoIsle

/// 首頁倒數停住、網站封鎖頁標語亂跳且沒有圖片、稀有度名稱的回歸測試。
@MainActor
final class CountdownAndShieldTests: XCTestCase {
    // MARK: - 倒數

    private final class Counter { var ticks = 0 }

    private struct TickingChild: View {
        let counter: Counter
        var body: some View { Color.clear.onTick(every: 0.5) { _ in counter.ticks += 1 } }
    }

    /// 和首頁一樣：上層重畫得比下層的計時間隔還勤。
    private struct BusyParent: View {
        let counter: Counter
        var body: some View {
            TimelineView(.periodic(from: .now, by: 0.2)) { context in
                VStack {
                    Text("\(context.date.timeIntervalSince1970)")
                    TickingChild(counter: counter)
                }
            }
        }
    }

    func testCountdownKeepsTickingWhileParentRedraws() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let counter = Counter()
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: BusyParent(counter: counter))
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(4))
        // 正常約 7～8 次；計時器被換掉時實測只有 2 次
        XCTAssertGreaterThanOrEqual(counter.ticks, 5, "上層一直重畫時，倒數不能停住")
    }

    // MARK: - 網站封鎖頁

    private func extensionResource(_ name: String) throws -> URL {
        let plugIns = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        return plugIns.appendingPathComponent("ChronoIsleSafariExtension.appex/\(name)")
    }

    func testBlockedPageShowsPictureAndKeepsOneQuote() async throws {
        let script = try String(contentsOf: extensionResource("content.js"), encoding: .utf8)
        let picture = try Data(contentsOf: extensionResource("backdrop.jpg")).base64EncodedString()
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        // 不放進視窗的話，WebKit 會當成背景網頁，把計時器放慢
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIViewController()
        window.isHidden = false
        window.rootViewController?.view.addSubview(web)
        defer { window.isHidden = true }
        web.loadHTMLString("<body>feed</body>", baseURL: URL(string: "https://x.com/"))
        // 一定要等到真正的網頁載完才注入；機器慢時要十幾秒，太早注入會跟著空白頁一起被換掉
        var isLoaded = false
        for _ in 0..<120 where !isLoaded {
            try await Task.sleep(for: .milliseconds(500))
            let value = try? await web.evaluateJavaScript("document.readyState === 'complete' && document.body?.textContent === 'feed'")
            isLoaded = value as? Bool ?? false
        }
        XCTAssertTrue(isLoaded, "測試網頁沒有載入")

        _ = try await web.evaluateJavaScript("""
        window.browser = {
          storage: { local: { set: async () => {}, get: async () => ({ phonebia_state: {
            autoTriggerAlarm: false, schedules: [], passes: [],
            websites: [{ domain: "x.com", displayName: "X", isEnabled: true, alwaysBlock: true }],
            quotes: Array.from({ length: 50 }, (_, i) => "Q" + i)
          } }) } },
          runtime: { sendMessage: async () => "\(picture)" }
        };
        true
        """)
        _ = try await web.evaluateJavaScript(script + "\n;true")

        let probe = """
        (() => {
          const root = document.querySelector("[id$=web-shield-root]")?.shadowRoot;
          return [root?.querySelector("h1")?.textContent ?? "", root?.querySelector("canvas")?.dataset.ready ?? ""];
        })()
        """
        var quotes: Set<String> = []
        for _ in 0..<4 {
            // 等封鎖畫面出現（或被清掉後補回來）再取樣，不賭固定秒數
            var value = try await web.evaluateJavaScript(probe)
            for _ in 0..<30 where !((value as? [String])?.last == "1") {
                try await Task.sleep(for: .milliseconds(500))
                value = try await web.evaluateJavaScript(probe)
            }
            let result = try XCTUnwrap(value as? [String])
            quotes.insert(result[0])
            XCTAssertEqual(result[1], "1", "封鎖頁要有背景圖片")
            // 停留期間也不能換句
            try await Task.sleep(for: .seconds(2))
            let later = try await web.evaluateJavaScript(probe)
            quotes.insert((later as? [String])?.first ?? "")
            // 模擬網頁自己重畫，把封鎖畫面清掉
            _ = try await web.evaluateJavaScript("document.querySelector('[id$=web-shield-root]')?.remove(); true")
        }
        XCTAssertEqual(quotes.count, 1, "封鎖畫面被清掉再補上時，標語不能一直換：\(quotes)")
        XCTAssertNotEqual(quotes.first, "")
    }

    func testSyncURLCarriesBackdropWithoutBreakingRules() throws {
        let picture = Data([0xFB, 0xFF, 0x00, 0x10])
        let url = try XCTUnwrap(SafariSyncBuilder.makeSyncURL(from: .seededDefault(), returnToDomain: "x.com", backdrop: picture))
        XCTAssertTrue(url.absoluteString.hasSuffix("&img=-_8AEA"))
        XCTAssertEqual(SafariSyncBuilder.decodeSyncPayload(from: url)?.returnTo, "x.com")
        XCTAssertTrue(url.absoluteString.contains("#chronoisle_sync="), "同步前綴不能和 Phonebia 相同")
    }

    func testLargePhotoIsCompressedForSync() throws {
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 2400)).image { context in
            for i in 0..<4000 {
                UIColor(hue: CGFloat(i % 97) / 97, saturation: 1, brightness: 1, alpha: 1).setFill()
                context.fill(CGRect(x: (i * 37) % 1600, y: (i * 91) % 2400, width: 40, height: 40))
            }
        }
        let jpeg = try XCTUnwrap(CustomMediaManager.compactJPEG(from: XCTUnwrap(photo.pngData())))
        XCTAssertLessThanOrEqual(jpeg.count, 30_000)
        XCTAssertNotNil(UIImage(data: jpeg))
    }

    // MARK: - 稀有度

    func testRarityUsesPlainNamesAndKeepsStoredValues() {
        XCTAssertEqual(BuildingRarity.allCases.map(\.label), ["普通", "稀有", "史詩", "傳奇"])
        XCTAssertEqual(BuildingRarity.allCases.map(\.rawValue), ["ed1", "ed2", "ed3", "ed4"])
    }
}
