import Foundation
import UIKit

public enum RedirectClaimOutcome: Equatable, Sendable {
    case none
    case tooShort(elapsedSeconds: Int, requiredSeconds: Int)
    case grantedDoubleBonus(targetName: String, elapsedSeconds: Int, repairedRuin: Bool)
    case dailyBonusLimitReached(targetName: String, elapsedSeconds: Int, repairedRuin: Bool)
}

@MainActor
public final class LearningRedirectService {
    public static let shared = LearningRedirectService()
    public static let requiredStaySeconds = 180
    public static let maxDailyDoubleBonuses = 3

    private init() {}

    public func beginRedirect(
        to target: LearningRedirectTarget,
        fromL3Breach: Bool,
        store: PhonebiaStore = .shared,
        now: Date = Date(),
        openURLAction: ((URL) -> Void)? = nil
    ) {
        let eventID = AlarmCoordinator.shared.activeBreach?.eventID
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .redirectedToStudy)

        let claim = RedirectPendingClaim(
            targetName: target.name,
            urlScheme: target.urlScheme,
            leftAt: now,
            fromL3Breach: fromL3Breach
        )
        store.setPendingRedirectClaim(claim)

        if let url = URL(string: target.urlScheme) {
            if let openURLAction {
                openURLAction(url)
            } else {
                UIApplication.shared.open(url, options: [:]) { [weak self] opened in
                    guard !opened else { return }
                    Task { @MainActor in
                        self?.handleRedirectOpenFailure(target: target, eventID: eventID, store: store)
                    }
                }
            }
        } else {
            handleRedirectOpenFailure(target: target, eventID: eventID, store: store)
        }
    }

    /// 學習 App 沒裝或網址打不開：撤回待領獎勵，也不把這次算進「導流讀書」次數。
    public func handleRedirectOpenFailure(
        target: LearningRedirectTarget,
        eventID: UUID?,
        store: PhonebiaStore = .shared
    ) {
        store.setPendingRedirectClaim(nil)
        if let eventID {
            store.finalizeBreach(id: eventID, outcome: .dismissed)
        }
        store.statusBannerMessage = "打不開「\(target.name)」，請確認已安裝，或到「防線 → 代價與導流」更換學習目標"
    }

    @discardableResult
    public func evaluateReturnOnActive(
        store: PhonebiaStore = .shared,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> RedirectClaimOutcome {
        guard let claim = store.state.pendingRedirectClaim else {
            return .none
        }
        store.setPendingRedirectClaim(nil)

        let elapsed = max(0, Int(now.timeIntervalSince(claim.leftAt)))
        guard elapsed >= Self.requiredStaySeconds else {
            store.statusBannerMessage = "停留學習 App \(elapsed) 秒（滿 \(Self.requiredStaySeconds) 秒可獲雙倍充能與免費修復廢墟）"
            return .tooShort(elapsedSeconds: elapsed, requiredSeconds: Self.requiredStaySeconds)
        }

        let repairedRuin = store.repairOneRuinedBuildingFromRedemption(at: now) != nil
        let granted = store.recordDoubleBonusGrant(at: now, calendar: calendar)
        if granted {
            let suffix = repairedRuin ? "，並免費重建了 1 棟廢墟！" : "！"
            store.statusBannerMessage = "太棒了！在 \(claim.targetName) 專注 \(max(1, elapsed / 60)) 分鐘，已核發雙倍充能\(suffix)"
            return .grantedDoubleBonus(
                targetName: claim.targetName,
                elapsedSeconds: elapsed,
                repairedRuin: repairedRuin
            )
        } else {
            let suffix = repairedRuin ? "（並免費重建了 1 棟廢墟）" : ""
            store.statusBannerMessage = "已完成 \(claim.targetName) 學習停留\(suffix)（今日 \(Self.maxDailyDoubleBonuses) 次雙倍充能額度已滿）"
            return .dailyBonusLimitReached(
                targetName: claim.targetName,
                elapsedSeconds: elapsed,
                repairedRuin: repairedRuin
            )
        }
    }
}
