import SwiftUI
import UIKit

public struct IsleYearInReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var slide = 0
    @State private var island: UIImage?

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
                        0, eyebrow: "01 · 市長稱號",
                        title: summary.mayorTitle,
                        bigStat: "\(summary.totalFocusMinutes) 分鐘",
                        detail: "今年你共完成 \(summary.totalFocusSessions) 場專注開工，每一分鐘都在天空堆疊成真實建築。"
                    ).tag(0)

                    slideView(
                        1, eyebrow: "02 · 怪獸攻防戰",
                        title: "自制率 \(summary.selfBrakePercent)%",
                        bigStat: "\(summary.totalBlockedImpulses) 次擊退",
                        detail: "最大宿敵 App：\(summary.topNemesisAppName)（\(summary.topNemesisBreaches) 次觸發）。成功修復 \(summary.totalRuinsRepaired) 棟廢墟。"
                    ).tag(1)

                    slideView(
                        2, eyebrow: "03 · 學習紅利",
                        title: "把衝動導流成實力",
                        bigStat: "\(summary.studyRedirectCount) 次導流",
                        detail: "累計完成 \(summary.flashcardReviews) 次閃卡複習，最長連勝 \(summary.bestStreakDays) 天。"
                    ).tag(2)

                    slideView(
                        3, eyebrow: "04 · 建築收藏",
                        title: "奇蹟圖鑑 \(summary.discoveredBuildingCount) / \(summary.totalCatalogCount)",
                        bigStat: summary.highestRarity.label,
                        detail: summary.signatureBuilding.map { "鎮島之寶：\($0.definition.name)" } ?? "持續開工解鎖你的鎮島地標！"
                    ).tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
            }
        }
        .preferredColorScheme(.dark)
        .task {
            let world = store.state.isleWorld
            island = await Task.detached(priority: .userInitiated) {
                IsleMiniatureCache.shared.islandSnapshot(buildings: world.placedBuildings, lands: world.lands, time: .dusk)
            }.value
        }
    }

    /// 每頁的主視覺：第一頁是自己的島，最後一頁是鎮島之寶。
    @ViewBuilder
    private func artwork(for index: Int) -> some View {
        switch index {
        case 0:
            if let island {
                Image(uiImage: island).resizable().scaledToFit()
            } else {
                Color.clear
            }
        case 1:
            reviewSymbol("shield.lefthalf.filled", IsleTheme.breakingRed)
        case 2:
            reviewSymbol("book.closed.fill", IsleTheme.islandMint)
        default:
            if let signature = summary.signatureBuilding {
                IsleMiniatureView(instance: signature, time: .dusk)
            } else {
                IsleMiniatureView(definition: IsleBuildingCatalog.allEntries[0], silhouette: true)
            }
        }
    }

    private func reviewSymbol(_ name: String, _ color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: 84))
            .foregroundStyle(color)
            .frame(width: 170, height: 170)
            .background(color.opacity(0.14))
            .clipShape(Circle())
    }

    private func slideView(_ index: Int, eyebrow: String, title: String, bigStat: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            artwork(for: index)
                .frame(maxWidth: .infinity)
                .frame(height: 250)
                .padding(.top, 8)
                .accessibilityHidden(true)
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
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(detail)
                .font(IsleTheme.body(15))
                .foregroundStyle(IsleTheme.mistSecondary)
                .lineSpacing(5)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(28)
    }
}
