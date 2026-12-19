import SwiftUI
import UIKit

public struct IslePostcardShareView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var renderedImage: UIImage?

    public init() {}

    private var summary: IsleYearInReviewSummary {
        BehaviorAnalyticsEngine.buildYearInReview(in: store.state)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    postcardCanvas
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.45), radius: 18, y: 8)

                    if let renderedImage {
                        ShareLink(
                            item: Image(uiImage: renderedImage),
                            preview: SharePreview("Chrono Isle 島嶼明信片", image: Image(uiImage: renderedImage))
                        ) {
                            Label("分享 9:16 島嶼夜景明信片", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(IsleActionButtonStyle())
                    }
                }
                .padding(20)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("島嶼明信片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .onAppear {
                let renderer = ImageRenderer(content: postcardCanvas.frame(width: 340, height: 520))
                renderer.scale = 2.0
                renderedImage = renderer.uiImage
            }
        }
    }

    private var postcardCanvas: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.06, blue: 0.14),
                    Color(red: 0.08, green: 0.17, blue: 0.30),
                    Color(red: 0.15, green: 0.25, blue: 0.40)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 18) {
                Text("CHRONO ISLE · POSTCARD")
                    .font(IsleTheme.eyebrow(11, weight: .bold))
                    .foregroundStyle(IsleTheme.skyCyan)
                    .tracking(2.0)

                Spacer()

                // Stylized night island emblem
                ZStack {
                    Circle()
                        .fill(IsleTheme.dawnAmber.opacity(0.18))
                        .frame(width: 170, height: 170)
                    Image(systemName: "building.2.crop.circle.fill")
                        .font(.system(size: 92))
                        .foregroundStyle(IsleTheme.dawnAmber)
                }

                VStack(spacing: 6) {
                    Text(summary.mayorTitle)
                        .font(IsleTheme.display(24, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                        .multilineTextAlignment(.center)
                    Text("已解鎖 \(summary.discoveredBuildingCount) / \(summary.totalCatalogCount) 座奇蹟建築")
                        .font(IsleTheme.body(14))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }

                Spacer()

                HStack(spacing: 18) {
                    statBlock("\(summary.totalFocusMinutes)m", "專注分鐘")
                    statBlock("\(summary.totalBlockedImpulses)", "擊退衝動")
                    statBlock("\(summary.bestStreakDays)d", "連勝天數")
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .font(IsleTheme.eyebrow(10))
                    .foregroundStyle(IsleTheme.mistSecondary)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, minHeight: 460)
    }

    private func statBlock(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(IsleTheme.numeric(17, weight: .bold)).foregroundStyle(IsleTheme.dawnAmber)
            Text(label).font(IsleTheme.body(11)).foregroundStyle(IsleTheme.mistSecondary)
        }
    }
}
