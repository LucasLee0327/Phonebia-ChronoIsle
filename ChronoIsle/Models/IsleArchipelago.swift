import Foundation

/// 全群島共用的地塊座標。主島是 (0...4, 0...4)，往外擴建的島接著往下數，可以是負數。
/// 舊紀錄只有主島座標，因此不需要轉換。
public struct IsleTile: Hashable, Codable, Sendable {
    public var x: Int
    public var y: Int

    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    /// 這格屬於哪一座島。
    public var plot: IslePlot { IslePlot(Self.floorDivide(x), Self.floorDivide(y)) }
    /// 在自己那座島上的第幾格（0...4）。
    public var localX: Int { x - plot.x * IsleBuildingCatalog.gridSize }
    public var localY: Int { y - plot.y * IsleBuildingCatalog.gridSize }

    private static func floorDivide(_ value: Int) -> Int {
        Int((Double(value) / Double(IsleBuildingCatalog.gridSize)).rounded(.down))
    }
}

/// 一座 5×5 的方形島，以「島」為單位的座標；主島是 (0, 0)。
public struct IslePlot: Hashable, Codable, Sendable, Identifiable {
    public var x: Int
    public var y: Int
    public var id: String { "\(x),\(y)" }

    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    public static let home = IslePlot(0, 0)

    public var neighbors: [IslePlot] {
        [IslePlot(x + 1, y), IslePlot(x, y + 1), IslePlot(x - 1, y), IslePlot(x, y - 1)]
    }

    public var tiles: [IsleTile] {
        let size = IsleBuildingCatalog.gridSize
        return (0..<size).flatMap { ly in (0..<size).map { lx in tile(lx, ly) } }
    }

    public func tile(_ localX: Int, _ localY: Int) -> IsleTile {
        IsleTile(x * IsleBuildingCatalog.gridSize + localX, y * IsleBuildingCatalog.gridSize + localY)
    }
}

/// 鏡頭正在看哪裡。
public enum IsleFocus: Hashable, Sendable {
    case plot(IslePlot)
    case all
}

/// 連接兩座相鄰島嶼的橋；`from` 是座標較小的那一座。
public struct IsleBridge: Hashable, Sendable {
    public let from: IslePlot
    public let alongX: Bool
}

/// 島與島之間的距離與世界座標換算；3D 與 2.5D 只差在間距。
public enum IsleGeometry {
    /// 兩座島中心的距離，單位是一格地塊。2.5D 的沙灘與碼頭比較寬，所以隔得遠一點。
    public static let skyPitch: Float = 7
    public static let seaPitch: Float = 8
    /// 橋不走正中央，才不會撞上瀑布與碼頭。
    public static let bridgeLane: Float = 1

    public static func position(of tile: IsleTile, pitch: Float) -> (x: Float, z: Float) {
        let center = position(of: tile.plot, pitch: pitch)
        return (center.x + Float(tile.localX) - 2, center.z + Float(tile.localY) - 2)
    }

    public static func position(of plot: IslePlot, pitch: Float) -> (x: Float, z: Float) {
        (Float(plot.x) * pitch, Float(plot.y) * pitch)
    }

    /// 世界座標換回地塊；落在島與島之間或還沒開墾的地方回傳 nil。
    public static func tile(atX x: Float, z: Float, pitch: Float, plots: [IslePlot]) -> IsleTile? {
        guard x.isFinite, z.isFinite, abs(x) < 1000, abs(z) < 1000 else { return nil }
        let plot = IslePlot(Int((x / pitch).rounded()), Int((z / pitch).rounded()))
        guard plots.contains(plot) else { return nil }
        let lx = Int((x - Float(plot.x) * pitch + 2.5).rounded(.down))
        let ly = Int((z - Float(plot.y) * pitch + 2.5).rounded(.down))
        let range = 0..<IsleBuildingCatalog.gridSize
        return range.contains(lx) && range.contains(ly) ? plot.tile(lx, ly) : nil
    }

    public static func bridges(between plots: [IslePlot]) -> [IsleBridge] {
        let owned = Set(plots)
        return plots.flatMap { plot -> [IsleBridge] in
            var found: [IsleBridge] = []
            if owned.contains(IslePlot(plot.x + 1, plot.y)) { found.append(IsleBridge(from: plot, alongX: true)) }
            if owned.contains(IslePlot(plot.x, plot.y + 1)) { found.append(IsleBridge(from: plot, alongX: false)) }
            return found
        }
    }

    /// 橋的中心點。
    public static func position(of bridge: IsleBridge, pitch: Float) -> (x: Float, z: Float) {
        let c = position(of: bridge.from, pitch: pitch)
        return bridge.alongX ? (c.x + pitch / 2, c.z - bridgeLane) : (c.x + bridgeLane, c.z + pitch / 2)
    }

    /// 鏡頭對準的中心，以及要看到的範圍半徑（以島中心計，不含島本身）。
    public static func framing(_ focus: IsleFocus, plots: [IslePlot], pitch: Float) -> (x: Float, z: Float, reach: Float) {
        if case .plot(let plot) = focus {
            let c = position(of: plot, pitch: pitch)
            return (c.x, c.z, 0)
        }
        let xs = plots.map { Float($0.x) * pitch }, zs = plots.map { Float($0.y) * pitch }
        guard let minX = xs.min(), let maxX = xs.max(), let minZ = zs.min(), let maxZ = zs.max() else { return (0, 0, 0) }
        let dx = (maxX - minX) / 2, dz = (maxZ - minZ) / 2
        return ((minX + maxX) / 2, (minZ + maxZ) / 2, (dx * dx + dz * dz).squareRoot())
    }
}

/// 擴建規則：每收集 20 棟建築就能再接一座島，最多 3×3 共 9 座。
/// 一座島有 25 格，所以永遠在島滿之前就能擴建。
public enum IsleExpansion {
    public static let buildingsPerPlot = 20
    public static let reach = 1
    public static let maxPlots = 9

    /// 累計開箱數；清空島嶼或收進倉庫都不會讓進度倒退。
    public static func collectedCount(in world: IsleWorldState) -> Int {
        max(world.totalGiftsUnboxed, world.buildings.filter { !$0.isGiftBox }.count)
    }

    public static func requiredCount(in world: IsleWorldState) -> Int {
        world.plots.count * buildingsPerPlot
    }

    public static func remainingCount(in world: IsleWorldState) -> Int {
        max(0, requiredCount(in: world) - collectedCount(in: world))
    }

    public static func isComplete(_ world: IsleWorldState) -> Bool { world.plots.count >= maxPlots }

    public static func canExpand(_ world: IsleWorldState) -> Bool {
        !isComplete(world) && remainingCount(in: world) == 0
    }

    /// 可以接上新島的位置：緊鄰現有島嶼，且在 3×3 範圍內。
    public static func openSlots(in world: IsleWorldState) -> [IslePlot] {
        let owned = Set(world.plots)
        var seen = owned
        return world.plots.flatMap(\.neighbors).filter { slot in
            abs(slot.x) <= reach && abs(slot.y) <= reach && seen.insert(slot).inserted
        }
    }

    @discardableResult
    public static func expand(_ world: inout IsleWorldState, at slot: IslePlot) -> Bool {
        guard canExpand(world), openSlots(in: world).contains(slot) else { return false }
        world.plots.append(slot)
        return true
    }
}

public extension IsleBuildingInstance {
    var tile: IsleTile {
        get { IsleTile(gridX, gridY) }
        set {
            gridX = newValue.x
            gridY = newValue.y
        }
    }
}

public extension IsleWorldState {
    var capacity: Int { plots.count * IsleBuildingCatalog.totalTiles }

    func isLand(_ tile: IsleTile) -> Bool { plots.contains(tile.plot) }

    func building(at tile: IsleTile) -> IsleBuildingInstance? {
        buildings.first { !$0.isInWarehouse && $0.tile == tile }
    }

    func buildings(on plot: IslePlot) -> [IsleBuildingInstance] {
        buildings.filter { !$0.isInWarehouse && $0.tile.plot == plot }
    }

    func plotName(_ plot: IslePlot) -> String {
        guard let index = plots.firstIndex(of: plot), index > 0 else { return "主島" }
        return "\(index + 1) 號島"
    }

    /// 例如「主島第 3 排第 2 格」。
    func placeName(_ tile: IsleTile) -> String {
        "\(plotName(tile.plot))第 \(tile.localY + 1) 排第 \(tile.localX + 1) 格"
    }

    /// 打開首頁時先看最近落成的那座島。
    var latestPlot: IslePlot {
        buildings.last { !$0.isInWarehouse }?.tile.plot ?? .home
    }

    /// 選過的島若已不存在（例如還原了舊備份），退回預設。
    func resolvedFocus(_ focus: IsleFocus?) -> IsleFocus {
        switch focus {
        case .all?: return plots.count > 1 ? .all : .plot(.home)
        case .plot(let plot)? where plots.contains(plot): return .plot(plot)
        default: return .plot(latestPlot)
        }
    }
}
