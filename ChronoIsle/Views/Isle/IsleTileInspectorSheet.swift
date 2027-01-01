import SwiftUI

public struct IsleTileInspectorSheet: View {
    public enum Target: Identifiable {
        case building(UUID)
        case emptyTile(IsleTile)

        public var id: String {
            switch self {
            case .building(let uuid): return "b_\(uuid.uuidString)"
            case .emptyTile(let tile): return "t_\(tile.x)_\(tile.y)"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var cannotTurn = false
    public let target: Target
    public let onStartMove: (UUID) -> Void
    public let onUnbox: (UUID) -> Void

    public init(
        target: Target,
        onStartMove: @escaping (UUID) -> Void,
        onUnbox: @escaping (UUID) -> Void
    ) {
        self.target = target
        self.onStartMove = onStartMove
        self.onUnbox = onUnbox
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch target {
                    case .building(let id):
                        if let instance = store.state.isleWorld.buildings.first(where: { $0.id == id }) {
                            buildingDetail(instance)
                        } else {
                            Text("找不到此建築物件")
                                .foregroundStyle(IsleTheme.mistSecondary)
                        }
                    case .emptyTile(let tile):
                        emptyTileView(tile)
                    }
                }
                .padding(20)
            }
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var navigationTitle: String {
        switch target {
        case .building(let id):
            guard let b = store.state.isleWorld.buildings.first(where: { $0.id == id }) else { return "建築資訊" }
            if b.isGiftBox { return "待拆驚喜禮盒" }
            return b.definition.name
        case .emptyTile(let tile):
            return "空地 · \(store.state.isleWorld.placeName(tile))"
        }
    }

    @ViewBuilder
    private func buildingDetail(_ b: IsleBuildingInstance) -> some View {
        IsleMiniatureView(instance: b, time: .day, large: true)
            .padding(14)
            .frame(maxWidth: .infinity)
            .frame(height: 190)
            .background(IsleMiniatureBackdrop())
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        if b.isGiftBox {
            IsleCard(borderColor: IsleTheme.dawnAmber.opacity(0.6)) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("🎁 專注完工空投禮盒")
                        .font(IsleTheme.display(20, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text(b.earnedReason)
                        .font(IsleTheme.body(14))
                        .foregroundStyle(IsleTheme.mistSecondary)
                    Text("點擊下方按鈕，看看裡面是哪一座奇蹟建築！")
                        .font(IsleTheme.body(12, weight: .medium))
                        .foregroundStyle(IsleTheme.dawnAmber)
                }
            }

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                onUnbox(b.id)
                dismiss()
            } label: {
                Label("立即開箱揭曉建築", systemImage: "gift.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(IsleActionButtonStyle())
        } else {
            let def = b.definition
            IsleCard(borderColor: b.isRuined ? IsleTheme.breakingRed.opacity(0.65) : def.rarity.color.opacity(0.55)) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(def.name)
                            .font(IsleTheme.display(20, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Spacer()
                        Text(def.rarity.label)
                            .font(IsleTheme.eyebrow(11, weight: .bold))
                            .foregroundStyle(def.rarity.color)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(def.rarity.color.opacity(0.16))
                            .clipShape(Capsule())
                    }

                    Text(def.subtitle)
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.mistSecondary)

                    IsleRule()

                    HStack {
                        Text("系列")
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        IsleSeriesProgressLabel(series: def.series)
                    }
                    HStack {
                        Text("佔地")
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        Text(def.footprint.title)
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    HStack {
                        Text("座標位置")
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        Text(b.isInWarehouse ? "倉庫" : store.state.isleWorld.placeName(b.tile))
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    HStack {
                        Text("解鎖條件")
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        Text(def.unlockHint)
                            .font(IsleTheme.body(12, weight: .medium))
                            .foregroundStyle(IsleTheme.skyCyan)
                    }
                    HStack {
                        Text("落成戰績")
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        Text(b.earnedReason)
                            .font(IsleTheme.body(12, weight: .medium))
                            .foregroundStyle(IsleTheme.foamIvory)
                            .multilineTextAlignment(.trailing)
                    }
                }
                .font(IsleTheme.body(13))
            }

            if b.isRuined {
                IsleCard(borderColor: IsleTheme.breakingRed.opacity(0.7), backgroundColor: IsleTheme.breakingRed.opacity(0.12)) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("已遭 L3 大拇指怪獸踩成廢墟", systemImage: "flame.fill")
                            .font(IsleTheme.display(15, weight: .bold))
                            .foregroundStyle(IsleTheme.cautionYellow)
                        Text("別擔心，建築永遠不會消失！完成 15 分鐘開工、導流讀書 3 分鐘，或答對 3 張閃卡即可免費重建。")
                            .font(IsleTheme.body(13))
                            .foregroundStyle(IsleTheme.foamIvory.opacity(0.9))
                    }
                }

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    _ = store.repairBuilding(id: b.id)
                    dismiss()
                } label: {
                    Label("免費重建修復這棟建築", systemImage: "wrench.and.screwdriver.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle(fill: IsleTheme.islandMint, foreground: IsleTheme.deepOceanSlate))
            }

            HStack(spacing: 10) {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    dismiss()
                    onStartMove(b.id)
                } label: {
                    Label("移動", systemImage: "arrow.up.left.and.arrow.down.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleSecondaryButtonStyle())

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    cannotTurn = !store.rotateBuilding(id: b.id)
                } label: {
                    Label("旋轉", systemImage: "rotate.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleSecondaryButtonStyle())

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    _ = store.moveBuildingToWarehouse(id: b.id)
                    dismiss()
                } label: {
                    Label("收起", systemImage: "archivebox")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleSecondaryButtonStyle())
            }
            if cannotTurn {
                Text("旁邊太擠，轉不過去。先點「移動」換個寬一點的位置。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.dawnAmber)
            }
        }
    }

    @ViewBuilder
    private func emptyTileView(_ tile: IsleTile) -> some View {
        let world = store.state.isleWorld
        let stored = world.warehouseBuildings, taken = Set(world.occupancy.keys), ground = world.ground
        let warehouse = stored.filter { IsleDropEngine.anchor(for: $0, covering: tile, avoiding: taken, on: ground) != nil }
        IsleCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("這裡還是一片草地")
                    .font(IsleTheme.display(18, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                Text("完成一場專注開工就會自動在此空投禮盒，也可以從倉庫直接擺放已收集的建築。")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.mistSecondary)
            }
        }

        if stored.count > warehouse.count {
            Text("倉庫裡另外 \(stored.count - warehouse.count) 棟比較大，這裡放不下。點「擺設」可以先挪出空間。")
                .font(IsleTheme.body(12))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
        if !warehouse.isEmpty {
            IsleSectionHeader("WAREHOUSE", title: "從倉庫擺放至此", trailing: "\(warehouse.count) 棟")
            ForEach(warehouse) { item in
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    _ = store.placeBuilding(id: item.id, at: tile)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        IsleMiniatureView(instance: item)
                            .frame(width: 46, height: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.isGiftBox ? "🎁 待拆禮盒" : item.definition.name)
                                .font(IsleTheme.display(15, weight: .semibold))
                                .foregroundStyle(IsleTheme.foamIvory)
                            Text("\(item.footprint.title) · \(item.earnedReason)")
                                .font(IsleTheme.body(12))
                                .foregroundStyle(IsleTheme.mistSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(IsleTheme.dawnAmber)
                    }
                    .padding(12)
                    .background(IsleTheme.islandSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
