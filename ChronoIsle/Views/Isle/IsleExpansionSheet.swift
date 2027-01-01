import SwiftUI

/// 島嶼地圖：看每塊板塊的狀況、切換過去，或在旁邊接一塊新的。
public struct IsleExpansionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var chosen: IslePlot?
    @State private var plate: IslePlate?
    @State private var turn = 0

    public init() {}

    private var world: IsleWorldState { store.state.isleWorld }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headline
                    IslePlateMap(
                        world: world, chosen: chosen, preview: plate.map { ($0, turn) },
                        onOpen: { plot in
                            HapticAlarmEngine.shared.playHardwareClick()
                            router.islandFocus = .plot(plot)
                            dismiss()
                        },
                        onChoose: { slot in
                            HapticAlarmEngine.shared.playHardwareClick()
                            withAnimation(.snappy(duration: 0.25)) { chosen = slot }
                        }
                    )
                    .frame(height: 250)
                    if IsleExpansion.canExpand(world) { offers } else { lands }
                }
                .padding(20)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                if IsleExpansion.canExpand(world) { confirmBar }
            }
            .navigationTitle("擴建島嶼")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
        .onAppear {
            guard IsleExpansion.canExpand(world) else { return }
            // 先幫忙選好，直接按確認也能擴建
            plate = plate ?? IsleExpansion.offers(in: world).first
            if chosen == nil { chosen = IsleExpansion.openSlots(in: world).min { Self.farness($0) < Self.farness($1) } }
        }
    }

    /// 離主島近、偏前方的位置優先。
    private static func farness(_ plot: IslePlot) -> Int { (abs(plot.x) + abs(plot.y)) * 4 - plot.x - plot.y }

    // MARK: - 進度

    @ViewBuilder
    private var headline: some View {
        if IsleExpansion.isComplete(world) {
            message("這座島已經蓋到最大了", "\(IsleExpansion.maxPlots) 塊板塊全部連起來了。想換展示的建築，用「擺設」和倉庫輪流上場。")
        } else if IsleExpansion.canExpand(world) {
            message("選一塊新板塊", "在地圖上點 ＋ 決定接在哪裡，再從下面三塊挑一塊。新禮盒會先落在新板塊上。")
        } else {
            VStack(alignment: .leading, spacing: 10) {
                message("再開箱 \(IsleExpansion.remainingCount(in: world)) 棟，就能選新板塊", "收齊一整個系列的 \(IsleSeries.size) 棟建築，也會多送一塊。")
                ProgressView(value: IsleExpansion.progress(in: world))
                    .tint(IsleTheme.dawnAmber)
                    .accessibilityLabel("擴建進度")
            }
        }
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(IsleTheme.display(20, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
            Text(detail)
                .font(IsleTheme.body(13))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
    }

    // MARK: - 三選一

    private var offers: some View {
        VStack(spacing: 12) {
            ForEach(IsleExpansion.offers(in: world)) { option in
                let isChosen = plate == option
                offerCard(option, isChosen: isChosen)
                    .contentShape(RoundedRectangle(cornerRadius: 20))
                    .onTapGesture {
                        guard !isChosen else { return }
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.snappy(duration: 0.25)) {
                            plate = option
                            turn = 0
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private func offerCard(_ option: IslePlate, isChosen: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            IslePlatePreview(plate: option, turn: isChosen ? turn : 0)
                .frame(maxWidth: .infinity)
                .frame(height: isChosen ? 210 : 130)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.13, green: 0.50, blue: 0.70), Color(red: 0.24, green: 0.68, blue: 0.80)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .clipped()
                .overlay(alignment: .topTrailing) {
                    if isChosen {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            turn = (turn + 1) % 4
                        } label: {
                            Label("轉方向", systemImage: "rotate.right").isleStageChip()
                        }
                        .buttonStyle(.plain)
                        .padding(12)
                    }
                }
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(option.title)
                        .font(IsleTheme.display(17, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text(option.blurb)
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.mistSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Text("\(option.capacity) 格可蓋")
                    .font(IsleTheme.numeric(12, weight: .bold))
                    .foregroundStyle(IsleTheme.islandMint)
                    .fixedSize()
            }
            .padding(14)
        }
        .background(IsleTheme.islandSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(isChosen ? IsleTheme.dawnAmber : IsleTheme.hairline, lineWidth: isChosen ? 2 : 0.7)
        )
    }

    private var confirmBar: some View {
        Button {
            guard let slot = chosen, let plate, store.expandIsland(at: slot, plate: plate, turn: turn) else { return }
            HapticAlarmEngine.shared.playSuccessPulse()
            router.islandFocus = .plot(slot)
            store.statusBannerMessage = "「\(plate.title)」接上了！之後的禮盒會先落在這裡。"
            dismiss()
        } label: {
            Text(confirmTitle).frame(maxWidth: .infinity)
        }
        .buttonStyle(IsleActionButtonStyle())
        .disabled(chosen == nil || plate == nil)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var confirmTitle: String {
        guard chosen != nil else { return "先在地圖上選位置" }
        return plate.map { "接上「\($0.title)」" } ?? "再挑一塊板塊"
    }

    // MARK: - 已有的板塊

    private var lands: some View {
        VStack(alignment: .leading, spacing: 10) {
            IsleSectionHeader("PLATES", title: "目前的板塊", trailing: "\(world.lands.count) 塊")
            ForEach(world.lands) { land in
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    router.islandFocus = .plot(land.plot)
                    dismiss()
                } label: {
                    HStack(spacing: 14) {
                        IslePlateIcon(plate: land.plate, turn: land.turn)
                            .frame(width: 76, height: 38)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(world.plotName(land.plot))
                                .font(IsleTheme.display(15, weight: .bold))
                                .foregroundStyle(IsleTheme.foamIvory)
                            Text(land.plate.blurb)
                                .font(IsleTheme.body(12))
                                .foregroundStyle(IsleTheme.mistSecondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Text("\(world.buildings(on: land.plot).count) 棟")
                            .font(IsleTheme.numeric(13, weight: .bold))
                            .foregroundStyle(IsleTheme.islandMint)
                    }
                    .padding(12)
                    .background(IsleTheme.islandSurface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 地圖

/// 縮到剛好放得下整座島的小地圖；方向和島上看到的一致。板塊很多時可以捲動。
private struct IslePlateMap: View {
    let world: IsleWorldState
    let chosen: IslePlot?
    let preview: (plate: IslePlate, turn: Int)?
    let onOpen: (IslePlot) -> Void
    let onChoose: (IslePlot) -> Void

    var body: some View {
        let slots = IsleExpansion.isComplete(world) ? [] : IsleExpansion.openSlots(in: world)
        let ready = IsleExpansion.canExpand(world)
        GeometryReader { geo in
            let all = world.plots + slots
            let across = all.map { CGFloat($0.x - $0.y) }, down = all.map { CGFloat($0.x + $0.y) }
            let left = across.min() ?? 0, right = across.max() ?? 0, top = down.min() ?? 0, bottom = down.max() ?? 0
            // 每塊寬 w、高 w/2；太小會點不到，所以有下限，放不下就捲動
            let fitting: CGFloat = min(geo.size.width / ((right - left) / 2 + 1), geo.size.height / ((bottom - top) / 4 + 0.5))
            let w = max(74, min(132, fitting))
            let content = CGSize(width: ((right - left) / 2 + 1) * w, height: ((bottom - top) / 4 + 0.5) * w)
            ScrollView([.horizontal, .vertical], showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    ForEach(slots) { slot in
                        place(openCell(slot, ready: ready, width: w), slot, left: left, top: top, width: w)
                    }
                    ForEach(world.lands) { land in
                        place(ownedCell(land, width: w), land.plot, left: left, top: top, width: w)
                    }
                }
                .frame(width: content.width, height: content.height, alignment: .topLeading)
                .frame(minWidth: geo.size.width, minHeight: geo.size.height)
            }
            .defaultScrollAnchor(.center)
            .scrollBounceBehavior(.basedOnSize, axes: [.horizontal, .vertical])
        }
        .background(IsleTheme.islandSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func place(_ cell: some View, _ plot: IslePlot, left: CGFloat, top: CGFloat, width: CGFloat) -> some View {
        cell.offset(
            x: (CGFloat(plot.x - plot.y) - left) * width / 2,
            y: (CGFloat(plot.x + plot.y) - top) * width / 4
        )
    }

    private func ownedCell(_ land: IsleLand, width: CGFloat) -> some View {
        Button { onOpen(land.plot) } label: {
            IslePlateIcon(plate: land.plate, turn: land.turn)
                .frame(width: width - 3, height: width / 2 - 1.5)
                .padding(EdgeInsets(top: 0.75, leading: 1.5, bottom: 0.75, trailing: 1.5))
                .contentShape(IsleDiamond())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("前往\(world.plotName(land.plot))")
    }

    private func openCell(_ slot: IslePlot, ready: Bool, width: CGFloat) -> some View {
        let isChosen = ready && chosen == slot
        return Button { onChoose(slot) } label: {
            ZStack {
                if isChosen, let preview {
                    IslePlateIcon(plate: preview.plate, turn: preview.turn)
                } else {
                    IsleDiamond().fill(ready ? IsleTheme.dawnAmber.opacity(0.10) : Color.black.opacity(0.12))
                    Image(systemName: ready ? "plus" : "lock.fill")
                        .font(.system(size: ready ? 15 : 10, weight: .bold))
                        .foregroundStyle(ready ? IsleTheme.dawnAmber : IsleTheme.mistSecondary.opacity(0.6))
                }
                IsleDiamond().stroke(
                    isChosen || ready ? IsleTheme.dawnAmber : IsleTheme.hairline,
                    style: StrokeStyle(lineWidth: isChosen ? 2.5 : 1.2, dash: isChosen ? [] : [5, 4])
                )
            }
            .frame(width: width - 6, height: width / 2 - 3)
            .padding(EdgeInsets(top: 1.5, leading: 3, bottom: 1.5, trailing: 3))
            .contentShape(IsleDiamond())
        }
        .buttonStyle(.plain)
        .disabled(!ready)
        .accessibilityLabel(label(slot))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private func label(_ slot: IslePlot) -> String {
        let sides: [(IslePlot, String)] = [
            (IslePlot(slot.x - 1, slot.y), "右下方"), (IslePlot(slot.x + 1, slot.y), "左上方"),
            (IslePlot(slot.x, slot.y - 1), "左下方"), (IslePlot(slot.x, slot.y + 1), "右上方"),
        ]
        let side = sides.first { world.plots.contains($0.0) }
        return side.map { "接在\(world.plotName($0.0))的\($0.1)" } ?? "空位"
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

/// 板塊的俯視小圖，和 2.5D 畫面同一個角度；道路、河流、樹林一眼看得出來。
struct IslePlateIcon: View {
    let plate: IslePlate
    var turn = 0

    var body: some View {
        Canvas { context, size in
            let span = CGFloat(IslePlate.span)
            let w = size.width / (span * 2), h = size.height / (span * 2)
            let grass = IsleBiomeColors(plate.biome).grass
            for y in IslePlate.localRange {
                for x in IslePlate.localRange {
                    guard let cell = plate.cell(x, y, turn: turn) else { continue }
                    let cx = size.width / 2 + CGFloat(x - y) * w, cy = size.height / 2 + CGFloat(x + y - 4) * h
                    var tile = Path()
                    // 稍微放大一點點，格子之間才不會露出縫
                    tile.move(to: CGPoint(x: cx, y: cy - h * 1.06))
                    tile.addLine(to: CGPoint(x: cx + w * 1.06, y: cy))
                    tile.addLine(to: CGPoint(x: cx, y: cy + h * 1.06))
                    tile.addLine(to: CGPoint(x: cx - w * 1.06, y: cy))
                    tile.closeSubpath()
                    let lift = 1 + Double(cell.level) * 0.10 + ((x + y) % 2 == 0 ? 0.03 : 0)
                    context.fill(tile, with: .color(Self.color(cell.ground, grass: grass, lift: lift)))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private static func color(_ ground: IsleGround, grass: IslePaint, lift: Double) -> Color {
        func mix(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: min(1, r * lift), green: min(1, g * lift), blue: min(1, b * lift))
        }
        let r = Double(grass.r), g = Double(grass.g), b = Double(grass.b)
        switch ground {
        case .grass: return mix(r, g, b)
        case .paved: return mix(0.80, 0.76, 0.68)
        case .road, .stairs: return mix(0.90, 0.84, 0.72)
        case .bridge: return mix(0.68, 0.48, 0.32)
        case .water: return mix(0.32, 0.70, 0.90)
        case .fountain: return mix(0.45, 0.80, 0.95)
        case .grove: return mix(r * 0.62, g * 0.68, b * 0.60)
        case .rock: return mix(0.60, 0.61, 0.64)
        case .flowers: return mix(0.95, 0.66, 0.78)
        case .crops: return mix(0.93, 0.78, 0.36)
        }
    }
}

/// 選項卡上的實景圖：用和島上同一套地形畫出來。
struct IslePlatePreview: View {
    let plate: IslePlate
    let turn: Int
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                IslePlateIcon(plate: plate, turn: turn)
                    .aspectRatio(2, contentMode: .fit)
                    .padding(20)
                    .opacity(0.6)
            }
        }
        .task(id: "\(plate.rawValue)|\(turn)") {
            let land = IsleLand(.home, plate, turn: turn)
            image = await Task.detached(priority: .userInitiated) {
                IsleMiniatureCache.shared.islandSnapshot(buildings: [], lands: [land], time: .day, maxPixels: 1100)
            }.value
        }
        .accessibilityHidden(true)
    }
}
