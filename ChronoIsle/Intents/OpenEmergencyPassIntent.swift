import AppIntents
import Foundation

/// Opens Chrono Isle directly onto the 100% SILENT Emergency Pass flow (zero alarm sound).
public struct OpenEmergencyPassIntent: AppIntent {
    public static let title: LocalizedStringResource = "開啟無聲緊急通行申請"
    public static let description = IntentDescription(
        "全程靜音開啟 Chrono Isle 緊急通行通道，依冷靜倒數與防作弊驗證取得限時通行證，絕不會在公共場合誤響警報。"
    )
    public static let openAppWhenRun: Bool = true

    @Parameter(title: "目標 App（選填）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        AppRouter.shared.routeToSilentEmergencyPass(forAppID: targetApp?.id)
        return .result()
    }
}
