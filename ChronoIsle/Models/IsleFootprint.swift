import Foundation

/// 建築佔的格子。座標以基準格 (0, 0) 為原點，往右前方 (+x) 與左前方 (+y) 延伸。
public enum IsleFootprint: String, CaseIterable, Hashable, Sendable {
    case single, duo, trio, quad, square, block, corner

    public var title: String {
        switch self {
        case .single: return "1×1"
        case .duo: return "1×2"
        case .trio: return "1×3"
        case .quad: return "1×4"
        case .square: return "2×2"
        case .block: return "2×3"
        case .corner: return "直角 3 格"
        }
    }

    public var cells: [IsleTile] {
        switch self {
        case .single: return [IsleTile(0, 0)]
        case .duo: return Self.grid(2, 1)
        case .trio: return Self.grid(3, 1)
        case .quad: return Self.grid(4, 1)
        case .square: return Self.grid(2, 2)
        case .block: return Self.grid(3, 2)
        // 缺口朝正前方，庭院才看得到
        case .corner: return [IsleTile(0, 0), IsleTile(1, 0), IsleTile(0, 1)]
        }
    }

    private static func grid(_ w: Int, _ h: Int) -> [IsleTile] {
        (0..<h).flatMap { y in (0..<w).map { IsleTile($0, y) } }
    }

    public var size: Int { cells.count }

    /// 以基準格為軸轉 `turn` 個 90 度後佔的格子。
    public func cells(turn: Int) -> [IsleTile] { cells.map { $0.turned(turn) } }

    /// 佔地範圍的中心；模型以這裡為原點來雕。
    public var center: V3 {
        let w = (cells.map(\.x).max() ?? 0), h = (cells.map(\.y).max() ?? 0)
        return V3(Float(w) / 2, 0, Float(h) / 2)
    }

    /// 轉 180 度後佔的形狀一樣，只差基準格的位置。
    var sizeKey: String { self == .corner ? rawValue : "\(size)" }
}

public extension IsleTile {
    /// 與模型的 `IsleTransform(yaw:)` 同方向：正面（左前方）轉到右前方。
    func turned(_ turn: Int) -> IsleTile {
        var tile = self
        for _ in 0..<(((turn % 4) + 4) % 4) { tile = IsleTile(tile.y, -tile.x) }
        return tile
    }

    static func + (a: IsleTile, b: IsleTile) -> IsleTile { IsleTile(a.x + b.x, a.y + b.y) }
    static func - (a: IsleTile, b: IsleTile) -> IsleTile { IsleTile(a.x - b.x, a.y - b.y) }
}

public extension IsleBuildingInstance {
    var footprint: IsleFootprint { definition.footprint }

    /// 實際蓋住的每一格。
    var cells: [IsleTile] { cells(at: tile, turn: turn) }

    func cells(at tile: IsleTile, turn: Int) -> [IsleTile] { footprint.cells(turn: turn).map { $0 + tile } }
}
