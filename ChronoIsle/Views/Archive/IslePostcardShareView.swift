import SwiftUI
import UIKit

public struct IslePostcardShareView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var time: ResolvedTimeOfDay = .night
    @State private var island: UIImage?
    @State private var renderedImage: UIImage?

    /// 9:16，3 倍輸出剛好是限時動態的 1080×1920。
    private static let canvas = CGSize(width: 360, height: 640)

    public init() {}

    private var summary: IsleYearInReviewSummary {
        BehaviorAnalyticsEngine.buildYearInReview(in: store.state)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("時段", selection: $time) {
                        Text("清晨").tag(ResolvedTimeOfDay.dawn)
                        Text("白天").tag(ResolvedTimeOfDay.day)
                        Text("黃昏").tag(ResolvedTimeOfDay.dusk)
                        Text("夜晚").tag(ResolvedTimeOfDay.night)
                    }
                    .pickerStyle(.segmented)

                    postcardCanvas
                        .frame(width: Self.canvas.width, height: Self.canvas.height)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .scaleEffect(0.86)
                        .frame(width: Self.canvas.width * 0.86, height: Self.canvas.height * 0.86)
                        .shadow(color: .black.opacity(0.45), radius: 18, y: 8)

                    if let renderedImage {
                        ShareLink(
                            item: Image(uiImage: renderedImage),
                            preview: SharePreview("Chrono Isle 島嶼明信片", image: Image(uiImage: renderedImage))
                        ) {
                            Label("分享 9:16 島嶼明信片", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(IsleActionButtonStyle())
                    } else {
                        ProgressView("正在沖洗明信片…")
                            .tint(IsleTheme.dawnAmber)
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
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
            .task(id: time) { await develop() }
        }
    }

    @MainActor
    private func develop() async {
        renderedImage = nil
        let world = store.state.isleWorld
        let chosen = time
        let picture = await Task.detached(priority: .userInitiated) {
            IsleMiniatureCache.shared.islandSnapshot(buildings: world.placedBuildings, lands: world.lands, time: chosen)
        }.value
        guard !Task.isCancelled else { return }
        island = picture
        let renderer = ImageRenderer(content: postcardCanvas.frame(width: Self.canvas.width, height: Self.canvas.height))
        renderer.scale = 3
        renderedImage = renderer.uiImage
    }

    private var skyColors: [Color] {
        switch time {
        case .dawn: return [Color(red: 0.36, green: 0.38, blue: 0.66), Color(red: 0.86, green: 0.58, blue: 0.64), Color(red: 0.42, green: 0.54, blue: 0.70)]
        case .day: return [Color(red: 0.13, green: 0.40, blue: 0.74), Color(red: 0.24, green: 0.62, blue: 0.82), Color(red: 0.12, green: 0.46, blue: 0.66)]
        case .dusk: return [Color(red: 0.18, green: 0.15, blue: 0.38), Color(red: 0.68, green: 0.34, blue: 0.46), Color(red: 0.24, green: 0.20, blue: 0.40)]
        case .night: return [Color(red: 0.03, green: 0.06, blue: 0.14), Color(red: 0.08, green: 0.17, blue: 0.34), Color(red: 0.06, green: 0.13, blue: 0.26)]
        }
    }

    private var postcardCanvas: some View {
        ZStack {
            LinearGradient(colors: skyColors, startPoint: .top, endPoint: .bottom)

            if time == .night || time == .dawn {
                ForEach(0..<46, id: \.self) { i in
                    Circle()
                        .fill(Color.white.opacity(0.25 + 0.6 * Double(IsleScenery.noise(i, 61))))
                        .frame(width: 1.2 + 1.6 * CGFloat(IsleScenery.noise(i, 62)))
                        .position(
                            x: CGFloat(IsleScenery.noise(i, 63)) * Self.canvas.width,
                            y: CGFloat(IsleScenery.noise(i, 64)) * Self.canvas.height * 0.36
                        )
                }
            }

            VStack(spacing: 0) {
                Text("CHRONO ISLE · POSTCARD")
                    .font(IsleTheme.eyebrow(11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .tracking(2.0)
                    .padding(.top, 34)

                Text(summary.mayorTitle)
                    .font(IsleTheme.display(24, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                    .padding(.horizontal, 24)

                Spacer(minLength: 0)
                if let island {
                    Image(uiImage: island)
                        .resizable()
                        .scaledToFit()
                        .frame(width: Self.canvas.width * 1.04)
                } else {
                    Color.clear.frame(height: 240)
                }
                Spacer(minLength: 0)

                Text("已解鎖 \(summary.discoveredBuildingCount) / \(summary.totalCatalogCount) 座奇蹟建築")
                    .font(IsleTheme.body(14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.bottom, 14)

                HStack(spacing: 18) {
                    statBlock("\(summary.totalFocusMinutes)m", "專注分鐘")
                    statBlock("\(summary.totalBlockedImpulses)", "擊退衝動")
                    statBlock("\(summary.bestStreakDays)d", "連勝天數")
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 20)
                .background(Color.black.opacity(0.28))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .font(IsleTheme.eyebrow(10))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.top, 14)
                    .padding(.bottom, 30)
            }
        }
    }

    private func statBlock(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(IsleTheme.numeric(17, weight: .bold)).foregroundStyle(IsleTheme.cautionYellow)
            Text(label).font(IsleTheme.body(11)).foregroundStyle(.white.opacity(0.8))
        }
        .frame(minWidth: 62)
    }
}
