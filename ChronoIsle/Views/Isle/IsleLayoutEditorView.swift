import SwiftUI

/// 擺設模式：決定哪些建築上場、放在哪裡。每一步立即存檔，也都能復原。
public struct IsleLayoutEditorView: View {
    public struct Request: Identifiable {
        public let id = UUID()
        public var focus: IsleFocus
        public var carryingID: UUID?

        public init(focus: IsleFocus, carryingID: UUID? = nil) {
            self.focus = focus
            self.carryingID = carryingID
        }
    }

    /// 只要島上的內容或手上的建築變了，就重新計算視線。
    private struct Situation: Equatable {
        let buildings: [IsleBuildingInstance]
        let lands: [IsleLand]
        let carryingID: UUID?
    }

    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var focus: IsleFocus
    @State private var carryingID: UUID?
    @State private var hints: [IsleTile: IsleTileHint] = [:]
    @State private var hidden: [IsleBuildingInstance] = []
    @State private var history: [IsleDropEngine.Layout] = []
    @State private var note: String?
    /// 剛放好的那棟；放完還想轉個方向時，不用再點一次。
    @State private var lastPlacedID: UUID?
    @State private var isTidying = false
    private let time: ResolvedTimeOfDay

    public init(request: Request) {
        _focus = State(initialValue: request.focus)
        _carryingID = State(initialValue: request.carryingID)
        time = PhonebiaStore.shared.state.isleWorld.timeOfDayPreference.resolved()
    }

    private var world: IsleWorldState { store.state.isleWorld }

    private var carried: IsleBuildingInstance? {
        world.buildings.first { $0.id == carryingID }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stage
                VStack(alignment: .leading, spacing: 12) {
                    statusRow
                    warehouseTray
                }
                .padding(16)
                .background(IsleTheme.deepOceanSlate)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("擺設島嶼")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("復原", systemImage: "arrow.uturn.backward", action: undo)
                        .disabled(history.isEmpty || isTidying)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .task(id: Situation(buildings: world.buildings, lands: world.lands, carryingID: carryingID)) {
            await analyze()
        }
    }

    // MARK: - Stage

    private var stage: some View {
        IsleStageView(
            style: world.rendererStyle,
            stage: IsleStage(world: world, timeOfDay: time, focus: focus, carryingID: carried?.id, hints: hints),
            onSelectBuilding: { pickUp($0) },
            onSelectTile: { tapTile($0) }
        )
        .allowsHitTesting(!isTidying)
        .overlay(alignment: .bottom) {
            HStack(spacing: 8) {
                if world.plots.count > 1 { IsleFocusMenu(world: world, focus: $focus) }
                Spacer(minLength: 0)
                tidyButton
            }
            .buttonStyle(.plain)
            .padding(12)
        }
    }

    @ViewBuilder
    private var tidyButton: some View {
        let label = Label(isTidying ? "整理中…" : "自動整理", systemImage: "wand.and.stars").isleStageChip()
        if world.plots.count > 1 {
            Menu {
                if case .plot(let plot) = focus {
                    Button("只整理\(world.plotName(plot))") { tidy(plot) }
                }
                Button("整理全部，平均分到每塊板塊") { tidy(nil) }
            } label: { label }
                .disabled(isTidying)
        } else {
            Button { tidy(.home) } label: { label }
                .disabled(isTidying)
        }
    }

    // MARK: - Status

    @ViewBuilder
    private var statusRow: some View {
        if let carried {
            VStack(alignment: .leading, spacing: 10) {
                Text("要把「\(Self.name(carried))」放哪裡？")
                    .font(IsleTheme.display(15, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Text("佔地 \(carried.footprint.title)。綠色的格子看得清楚，紅色的會互相擋住；點有建築的格子可以交換。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.mistSecondary)
                if let note {
                    Text(note)
                        .font(IsleTheme.body(12, weight: .medium))
                        .foregroundStyle(IsleTheme.dawnAmber)
                }
                HStack(spacing: 10) {
                    Button("取消") { putDown() }
                        .buttonStyle(IsleSecondaryButtonStyle())
                    rotateButton(carried.id)
                    if !carried.isInWarehouse {
                        Button {
                            putAway(carried)
                        } label: {
                            Label("收起", systemImage: "archivebox")
                        }
                        .buttonStyle(IsleSecondaryButtonStyle())
                    }
                }
            }
        } else {
            HStack(alignment: .center, spacing: 10) {
                idleText
                if let lastPlacedID, world.buildings.contains(where: { $0.id == lastPlacedID }) {
                    Spacer(minLength: 0)
                    rotateButton(lastPlacedID).fixedSize()
                }
            }
        }
    }

    private func rotateButton(_ id: UUID) -> some View {
        Button { rotate(id) } label: {
            Label("旋轉", systemImage: "rotate.right")
        }
        .buttonStyle(IsleSecondaryButtonStyle())
        .disabled(isTidying)
        .accessibilityHint("轉 90 度")
    }

    private var idleText: some View {
        VStack(alignment: .leading, spacing: 4) {
            if hidden.isEmpty {
                Label("每棟建築都看得清楚", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(IsleTheme.islandMint)
            } else {
                Label("\(hidden.count) 棟不容易看到：\(hiddenNames)", systemImage: "eye.slash.fill")
                    .foregroundStyle(IsleTheme.dawnAmber)
                    .lineLimit(2)
            }
            Text(note ?? "點一棟建築來搬動，或從倉庫挑一棟上場。")
                .font(IsleTheme.body(12))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
        .font(IsleTheme.display(14, weight: .bold))
    }

    private var hiddenNames: String {
        let names = hidden.prefix(3).map(Self.name).joined(separator: "、")
        return hidden.count > 3 ? names + "…" : names
    }

    private static func name(_ item: IsleBuildingInstance) -> String {
        item.isGiftBox ? "待拆禮盒" : item.definition.name
    }

    // MARK: - Warehouse

    private var warehouseTray: some View {
        let stored = world.warehouseBuildings
        return VStack(alignment: .leading, spacing: 8) {
            Text("倉庫 \(stored.count) 棟")
                .font(IsleTheme.display(13, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
            if stored.isEmpty {
                Text("不想展示的建築可以收進來，隨時能再擺回去。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.mistSecondary)
                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 10) {
                        ForEach(stored) { item in
                            Button {
                                if carryingID == item.id { putDown() } else { pickUp(item.id) }
                            } label: {
                                warehouseCard(item)
                            }
                            .buttonStyle(.plain)
                            .disabled(isTidying)
                        }
                    }
                }
                .frame(height: 96)
            }
        }
    }

    private func warehouseCard(_ item: IsleBuildingInstance) -> some View {
        VStack(spacing: 4) {
            IsleMiniatureView(instance: item)
                .frame(width: 80, height: 62)
            Text(Self.name(item))
                .font(IsleTheme.body(11, weight: .medium))
                .foregroundStyle(IsleTheme.foamIvory)
                .lineLimit(1)
        }
        .padding(6)
        .frame(width: 92, height: 94)
        .background(IsleTheme.islandSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(carryingID == item.id ? IsleTheme.dawnAmber : IsleTheme.hairline, lineWidth: carryingID == item.id ? 2 : 0.7)
        )
    }

    // MARK: - Actions

    private func pickUp(_ id: UUID) {
        HapticAlarmEngine.shared.playHardwareClick()
        hints = [:]
        note = nil
        lastPlacedID = nil
        carryingID = id
    }

    private func putDown() {
        HapticAlarmEngine.shared.playHardwareClick()
        carryingID = nil
    }

    private func tapTile(_ tile: IsleTile) {
        guard let carried else {
            note = "先點一棟建築，或從下方倉庫挑一棟。"
            return
        }
        if !carried.isInWarehouse, carried.cells.contains(tile) {
            putDown()
            lastPlacedID = carried.id
            return
        }
        let before = IsleDropEngine.Layout(world)
        guard let result = store.placeBuilding(id: carried.id, at: tile) else {
            HapticAlarmEngine.shared.playHardwareClick()
            note = "這裡放不下 \(carried.footprint.title)，換個寬一點的位置或轉個方向。"
            return
        }
        HapticAlarmEngine.shared.playSuccessPulse()
        remember(before)
        carryingID = nil
        lastPlacedID = carried.id
        switch result {
        case .placed: note = "已放到\(world.placeName(tile))。"
        case .swapped(let id): note = "已和「\(name(of: id))」交換位置。"
        case .replaced(let ids): note = "「\(ids.map(name(of:)).joined(separator: "、"))」先收進倉庫了，點左上角可以復原。"
        }
    }

    private func rotate(_ id: UUID) {
        let before = IsleDropEngine.Layout(world)
        guard store.rotateBuilding(id: id) else {
            HapticAlarmEngine.shared.playHardwareClick()
            note = "旁邊太擠，轉不過去。"
            return
        }
        HapticAlarmEngine.shared.playHardwareClick()
        note = nil
        remember(before)
    }

    private func name(of id: UUID) -> String {
        world.buildings.first { $0.id == id }.map(Self.name) ?? "建築"
    }

    private func putAway(_ item: IsleBuildingInstance) {
        HapticAlarmEngine.shared.playHardwareClick()
        remember(IsleDropEngine.Layout(world))
        _ = store.moveBuildingToWarehouse(id: item.id)
        carryingID = nil
        note = "「\(Self.name(item))」已收進倉庫。"
    }

    private func remember(_ layout: IsleDropEngine.Layout) {
        history = history.suffix(49) + [layout]
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        HapticAlarmEngine.shared.playHardwareClick()
        carryingID = nil
        lastPlacedID = nil
        store.applyLayout(last)
        note = "已復原上一步。"
    }

    /// `plot` 為 nil 時整理整座島。計算放在背景，不卡住畫面。
    private func tidy(_ plot: IslePlot?) {
        HapticAlarmEngine.shared.playHardwareClick()
        carryingID = nil
        lastPlacedID = nil
        isTidying = true
        let snapshot = world
        Task {
            let planned = await Task.detached(priority: .userInitiated) {
                var next = snapshot
                if let plot { IsleDropEngine.tidy(plot, in: &next) } else { IsleDropEngine.tidyAll(in: &next) }
                return IsleDropEngine.Layout(next)
            }.value
            isTidying = false
            let before = IsleDropEngine.Layout(world)
            guard planned != before else {
                note = "已經是最清楚的擺法了。"
                return
            }
            remember(before)
            store.applyLayout(planned)
            note = "整理好了。不喜歡的話，點左上角復原。"
        }
    }

    private func analyze() async {
        let snapshot = world, item = carried
        let result = await Task.detached(priority: .userInitiated) {
            (IsleSightline.hidden(in: snapshot), item.map { IsleSightline.hints(for: $0, in: snapshot) } ?? [:])
        }.value
        // 期間又動了別棟：這次結果作廢，新的 task 會接手
        guard !Task.isCancelled else { return }
        hidden = result.0
        hints = result.1
    }
}
