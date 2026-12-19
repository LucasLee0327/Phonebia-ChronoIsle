import SwiftUI

public struct IsleYearInReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var slide = 0

    public init() {}

    private var summary: IsleYearInReviewSummary {
        BehaviorAnalyticsEngine.buildYearInReview(in: store.state)
    }

    public var body: some View {
        ZStack {
            IsleTheme.deepOceanSlate.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ANNUAL REPORT · \(String(summary.year))")
                            .font(IsleTheme.eyebrow(10, weight: .bold))
                            .foregroundStyle(IsleTheme.dawnAmber)
                            .tracking(1.6)
                        Text("年度奇蹟島回顧")
                            .font(IsleTheme.display(16, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(IsleTheme.foamIvory)
                            .frame(width: 32, height: 32)
                            .background(IsleTheme.islandSurface)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                IsleRule()

                TabView(selection: $slide) {
                    slideView(
                        eyebrow: "01 · 市長稱號",
                        title: summary.mayorTitle,
                        bigStat: "\(summary.totalFocusMinutes) 分鐘",
                        detail: "今年你共完成 \(summary.totalFocusSessions) 場專注開工，每一分鐘都在天空堆疊成真實建築。"
                    ).tag(0)

                    slideView(
                        eyebrow: "02 · 怪獸攻防戰",
                        title: "自制率 \(summary.selfBrakePercent)%",
                        bigStat: "\(summary.totalBlockedImpulses) 次擊退",
                        detail: "最大宿敵 App：\(summary.topNemesisAppName)（\(summary.topNemesisBreaches) 次觸發）。成功修復 \(summary.totalRuinsRepaired) 棟廢墟。"
                    ).tag(1)

                    slideView(
                        eyebrow: "03 · 學習紅利",
                        title: "把衝動導流成實力",
                        bigStat: "\(summary.studyRedirectCount) 次導流",
                        detail: "累計完成 \(summary.flashcardReviews) 次閃卡複習，最長連勝 \(summary.bestStreakDays) 天。"
                    ).tag(2)

                    slideView(
                        eyebrow: "04 · 建築收藏",
                        title: "奇蹟圖鑑 \(summary.discoveredBuildingCount) / \(summary.totalCatalogCount)",
                        bigStat: summary.highestRarity.code,
                        detail: summary.signatureBuilding.map { "鎮島之寶：\($0.definition.name)" } ?? "持續開工解鎖你的鎮島地標！"
                    ).tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
            }
        }
        .preferredColorScheme(.dark)
    }

    private func slideView(eyebrow: String, title: String, bigStat: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Text(eyebrow)
                .font(IsleTheme.eyebrow(12, weight: .bold))
                .foregroundStyle(IsleTheme.skyCyan)
                .tracking(1.6)
            Text(title)
                .font(IsleTheme.display(28, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
            Text(bigStat)
                .font(IsleTheme.heroDisplay(48, weight: .bold))
                .foregroundStyle(IsleTheme.dawnAmber)
            Text(detail)
                .font(IsleTheme.body(15))
                .foregroundStyle(IsleTheme.mistSecondary)
                .lineSpacing(5)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(28)
    }
}
