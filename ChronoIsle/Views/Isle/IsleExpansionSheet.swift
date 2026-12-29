import SwiftUI

/// 群島地圖：看每座島的狀況、切換過去，或在旁邊接一座新島。
public struct IsleExpansionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var chosen: IslePlot?
    @State private var shape: IsleShape?

    private static let cell = CGSize(width: 108, height: 62)

    public init() {}

    private var world: IsleWorldState { store.state.isleWorld }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    map
                    progress
                }
                .padding(20)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("擴建群島")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }

    /// 方向和島上看到的一致：右下、左下、左上、右上四面都能接。
    private var map: some View {
        ZStack {
            ForEach(world.lands) { land in
                let plot = land.plot
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    router.islandFocus = .plot(plot)
                    dismiss()
                } label: {
                    ownedCell(land)
                }
                .offset(offset(plot))
            }
            ForEach(IsleExpansion.openSlots(in: world)) { slot in
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    chosen = slot
                } label: {
                    openCell(slot)
                }
                .offset(offset(slot))
                .disabled(!IsleExpansion.canExpand(world))
                .accessibilityLabel(direction(slot))
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: Self.cell.height * 3 + 12)
    }

    private func offset(_ plot: IslePlot) -> CGSize {
        CGSize(
            width: CGFloat(plot.x - plot.y) * Self.cell.width / 2,
            height: CGFloat(plot.x + plot.y) * Self.cell.height / 2
        )
    }

    private func direction(_ slot: IslePlot) -> String {
        "在第 \(slot.y + 2) 排第 \(slot.x + 2) 個位置接新島"
    }

    private func ownedCell(_ land: IsleLand) -> some View {
        VStack(spacing: 1) {
            Text(world.plotName(land.plot)).font(IsleTheme.display(12, weight: .bold))
            Text("\(world.buildings(on: land.plot).count)/\(land.shape.capacity)").font(IsleTheme.numeric(11, weight: .bold))
        }
        .foregroundStyle(IsleTheme.foamIvory)
        .shadow(color: IsleTheme.deepOceanSlate, radius: 2)
        .frame(width: Self.cell.width - 6, height: Self.cell.height - 4)
        // 島形調暗當底：環礁、月牙中間是空的，字要在哪裡都看得清楚
        .background(IsleTheme.islandMint.opacity(0.45), in: IsleShapeIcon(shape: land.shape))
        .background(IsleTheme.islandSurface, in: IsleDiamond())
        .contentShape(IsleDiamond())
    }

    private func openCell(_ slot: IslePlot) -> some View {
        let ready = IsleExpansion.canExpand(world), isChosen = chosen == slot
        return Image(systemName: ready ? "plus" : "lock.fill")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(isChosen ? IsleTheme.deepOceanSlate : ready ? IsleTheme.dawnAmber : IsleTheme.mistSecondary)
            .frame(width: Self.cell.width - 6, height: Self.cell.height - 4)
            .background(isChosen ? IsleTheme.dawnAmber : IsleTheme.islandSurface, in: IsleDiamond())
            .overlay(
                IsleDiamond().stroke(
                    ready ? IsleTheme.dawnAmber : IsleTheme.hairline,
                    style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
                )
            )
            .contentShape(IsleDiamond())
    }

    @ViewBuilder
    private var progress: some View {
        if IsleExpansion.isComplete(world) {
            message("九座島全部連起來了", "想換展示的建築，用「擺設」和倉庫輪流上場。")
        } else if IsleExpansion.canExpand(world) {
            message("可以接一座新島了", "點地圖上的 ＋ 選位置，再挑一種形狀。新島會用橋和現在的島連在一起，之後的禮盒會先落在新島。")
            shapePicker
            Button {
                guard let slot = chosen, let shape, store.expandIsland(at: slot, shape: shape) else { return }
                HapticAlarmEngine.shared.playSuccessPulse()
                router.islandFocus = .plot(slot)
                store.statusBannerMessage = "\(shape.title)開墾完成！之後的禮盒會先落在這裡。"
                dismiss()
            } label: {
                Text(chosen == nil ? "先在地圖上選位置" : shape.map { "在這裡接\($0.title)" } ?? "再挑一種形狀")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(IsleActionButtonStyle())
            .disabled(chosen == nil || shape == nil)
        } else {
            let remaining = IsleExpansion.remainingCount(in: world)
            message("再開箱 \(remaining) 棟就能擴建", "每開箱 \(IsleExpansion.buildingsPerPlot) 棟建築，就能多接一座島，最多九座。")
            ProgressView(
                value: Double(min(IsleExpansion.collectedCount(in: world), IsleExpansion.requiredCount(in: world))),
                total: Double(IsleExpansion.requiredCount(in: world))
            )
            .tint(IsleTheme.dawnAmber)
        }
    }

    private var shapePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(IsleExpansion.openShapes(in: world)) { option in
                    let isChosen = shape == option
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        shape = option
                    } label: {
                        VStack(spacing: 6) {
                            IsleShapeIcon(shape: option)
                                .fill(isChosen ? IsleTheme.dawnAmber : IsleTheme.islandMint)
                                .frame(width: 84, height: 42)
                            Text(option.title).font(IsleTheme.display(12, weight: .bold))
                            Text("\(option.capacity) 格")
                                .font(IsleTheme.numeric(11))
                                .foregroundStyle(IsleTheme.mistSecondary)
                        }
                        .foregroundStyle(IsleTheme.foamIvory)
                        .padding(10)
                        .background(IsleTheme.islandSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(isChosen ? IsleTheme.dawnAmber : IsleTheme.hairline, lineWidth: isChosen ? 2 : 0.7)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(IsleTheme.display(18, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
            Text(detail)
                .font(IsleTheme.body(13))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
    }
}

private struct IsleDiamond: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}

/// 島的俯視輪廓，和 2.5D 畫面同一個角度。
struct IsleShapeIcon: Shape {
    let shape: IsleShape

    func path(in rect: CGRect) -> Path {
        // 7×7 的範圍轉 45 度後，寬高都是 14 個半格
        let w = rect.width / 14, h = rect.height / 14
        return Path { path in
            for cell in shape.cells {
                let x = rect.midX + CGFloat(cell.x - cell.y) * w
                let y = rect.midY + CGFloat(cell.x + cell.y - 4) * h
                path.move(to: CGPoint(x: x, y: y - h))
                path.addLine(to: CGPoint(x: x + w, y: y))
                path.addLine(to: CGPoint(x: x, y: y + h))
                path.addLine(to: CGPoint(x: x - w, y: y))
                path.closeSubpath()
            }
        }
    }
}
