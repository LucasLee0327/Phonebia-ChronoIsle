import SwiftUI

/// 島嶼畫面需要的全部資料；3D 與 2.5D 共用，首頁與擺設模式也共用。
public struct IsleStage {
    public var buildings: [IsleBuildingInstance]
    public var lands: [IsleLand]
    public var timeOfDay: ResolvedTimeOfDay
    public var focus: IsleFocus
    public var selectedBuildingID: UUID?
    public var selectedTile: IsleTile?
    /// 正拿在手上準備擺放的建築。此時其他建築會變淡，點擊一律以地塊為準，被擋住的空地也點得到。
    public var carryingID: UUID?
    public var hints: [IsleTile: IsleTileHint]
    /// 島往上移多少點；滿版時下方有面板，往上一點才會落在看得見的範圍中央。
    public var lift: CGFloat

    public init(
        world: IsleWorldState,
        timeOfDay: ResolvedTimeOfDay,
        focus: IsleFocus,
        selectedBuildingID: UUID? = nil,
        selectedTile: IsleTile? = nil,
        carryingID: UUID? = nil,
        hints: [IsleTile: IsleTileHint] = [:],
        lift: CGFloat = 0
    ) {
        buildings = world.placedBuildings
        lands = world.lands
        self.timeOfDay = timeOfDay
        self.focus = focus
        self.selectedBuildingID = selectedBuildingID
        self.selectedTile = selectedTile
        self.carryingID = carryingID
        self.hints = hints
        self.lift = lift
    }

    enum Mark {
        case selected, picked, clear, crowded
    }

    /// 每格該亮什麼顏色；沒有列出的格子不亮。
    var marks: [IsleTile: Mark] {
        var result: [IsleTile: Mark] = [:]
        if carryingID != nil {
            for (tile, hint) in hints { result[tile] = hint == .clear ? .clear : .crowded }
        } else if let selectedTile {
            result[selectedTile] = .selected
        }
        let highlighted = carryingID ?? selectedBuildingID
        if let highlighted, let item = buildings.first(where: { $0.id == highlighted }) {
            for cell in item.cells { result[cell] = .picked }
        }
        return result
    }

    func isFaded(_ id: UUID) -> Bool { carryingID != nil && carryingID != id }
}

extension IsleStage.Mark {
    var color: UIColor {
        switch self {
        case .selected: return UIColor(red: 1.0, green: 0.86, blue: 0.20, alpha: 1)
        case .picked: return UIColor(red: 1.0, green: 0.68, blue: 0.14, alpha: 1)
        case .clear: return UIColor(red: 0.30, green: 0.95, blue: 0.78, alpha: 1)
        case .crowded: return UIColor(red: 1.0, green: 0.36, blue: 0.30, alpha: 1)
        }
    }
}

/// 依使用者選的引擎顯示島嶼。
struct IsleStageView: View {
    let style: IsleRendererStyle
    let stage: IsleStage
    let onSelectBuilding: (UUID) -> Void
    let onSelectTile: (IsleTile) -> Void

    var body: some View {
        if style == .sky3D {
            IsleScene3DView(stage: stage, onSelectBuilding: onSelectBuilding, onSelectTile: onSelectTile)
        } else {
            IsleScene25DView(stage: stage, onSelectBuilding: onSelectBuilding, onSelectTile: onSelectTile)
        }
    }
}

/// 選擇要看哪一塊板塊，或看整座島。只有一塊時不需要出現。
struct IsleFocusMenu: View {
    let world: IsleWorldState
    @Binding var focus: IsleFocus

    var body: some View {
        Menu {
            Picker("看哪一塊", selection: $focus) {
                Label("全島", systemImage: "map").tag(IsleFocus.all)
                ForEach(world.plots) { plot in
                    Text("\(world.plotName(plot)) · \(world.buildings(on: plot).count) 棟").tag(IsleFocus.plot(plot))
                }
            }
        } label: {
            Label(title, systemImage: "map")
                .isleStageChip()
        }
        .accessibilityLabel("切換板塊，目前是\(title)")
    }

    private var title: String {
        switch focus {
        case .all: return "全島"
        case .plot(let plot): return world.plotName(plot)
        }
    }
}

extension View {
    /// 疊在島嶼畫面上的小按鈕樣式。
    func isleStageChip(fill: Color = Color.black.opacity(0.5), foreground: Color = IsleTheme.foamIvory) -> some View {
        self
            .font(IsleTheme.display(12, weight: .bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(fill, in: Capsule())
            .contentShape(Capsule())
    }
}
