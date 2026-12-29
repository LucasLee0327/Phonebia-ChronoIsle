import Foundation

/// 全群島共用的地塊座標。主島是 (0...4, 0...4)，每往外一座島加減 7，可以是負數。
/// 舊紀錄只有主島座標，因此不需要轉換。
public struct IsleTile: Hashable, Codable, Sendable {
    public var x: Int
    public var y: Int

    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    /// 這格屬於哪一座島。每座島佔 7×7 的範圍，主島用正中間的 5×5。
    public var plot: IslePlot { IslePlot(Self.block(x), Self.block(y)) }
    /// 在自己那座島上的位置（-1...5，正中央是 2）。
    public var localX: Int { x - plot.x * IsleShape.span }
    public var localY: Int { y - plot.y * IsleShape.span }

    private static func block(_ value: Int) -> Int {
        Int((Double(value - IsleShape.localRange.lowerBound) / Double(IsleShape.span)).rounded(.down))
    }
}

/// 島的位置，以「島」為單位；主島是 (0, 0)。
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

    public func tile(_ localX: Int, _ localY: Int) -> IsleTile {
        IsleTile(x * IsleShape.span + localX, y * IsleShape.span + localY)
    }
}

/// 一座已開墾的島：在哪裡、長什麼形狀。
public struct IsleLand: Hashable, Codable, Sendable, Identifiable {
    public var plot: IslePlot
    public var shape: IsleShape
    public var id: String { plot.id }

    public init(_ plot: IslePlot, _ shape: IsleShape) {
        self.plot = plot
        self.shape = shape
    }

    public static let home = IsleLand(.home, .square)

    public var tiles: [IsleTile] { shape.cells.map { plot.tile($0.x, $0.y) } }

    public func contains(_ tile: IsleTile) -> Bool {
        tile.plot == plot && shape.contains(tile.localX, tile.localY)
    }
}

/// 鏡頭正在看哪裡。
public enum IsleFocus: Hashable, Sendable {
    case plot(IslePlot)
    case all
}

/// 連接兩座相鄰島嶼的橋；長度依兩邊的海岸線而定。
public struct IsleBridge: Hashable, Sendable {
    public let alongX: Bool
    /// 橋中心的世界座標。
    public let x: Float
    public let z: Float
    public let length: Float
}

/// 島與島之間的距離與世界座標換算；3D 與 2.5D 只差在間距。
public enum IsleGeometry {
    /// 兩座島中心的距離，單位是一格地塊。2.5D 有沙灘與淺灘，所以隔得遠一點。
    public static let skyPitch: Float = 8.6
    public static let seaPitch: Float = 9.4
    /// 橋不走正中央，才不會撞上瀑布與碼頭：左右向的橋接第 1 排，前後向的橋接第 3 欄。
    static let laneY = 1
    static let laneX = 3

    public static func position(of tile: IsleTile, pitch: Float) -> (x: Float, z: Float) {
        let center = position(of: tile.plot, pitch: pitch)
        return (center.x + Float(tile.localX) - 2, center.z + Float(tile.localY) - 2)
    }

    public static func position(of plot: IslePlot, pitch: Float) -> (x: Float, z: Float) {
        (Float(plot.x) * pitch, Float(plot.y) * pitch)
    }

    /// 世界座標換回地塊；落在海上或還沒開墾的地方回傳 nil。
    public static func tile(atX x: Float, z: Float, pitch: Float, lands: [IsleLand]) -> IsleTile? {
        guard x.isFinite, z.isFinite, abs(x) < 1000, abs(z) < 1000 else { return nil }
        let plot = IslePlot(Int((x / pitch).rounded()), Int((z / pitch).rounded()))
        guard let land = lands.first(where: { $0.plot == plot }) else { return nil }
        let lx = Int((x - Float(plot.x) * pitch + 2.5).rounded(.down))
        let ly = Int((z - Float(plot.y) * pitch + 2.5).rounded(.down))
        return land.shape.contains(lx, ly) ? plot.tile(lx, ly) : nil
    }

    /// 2.5D 的前後順序，越大越靠近畫面前方。隔壁島的高樓會跨過海面疊到，所以整個群島一起排。
    /// 九座島全滿也只落在 200…1800 之間。
    public static func depth(_ tile: IsleTile) -> Float {
        let p = position(of: tile, pitch: seaPitch)
        return 1000 + (p.x + p.z) * 30 + p.x
    }

    public static func bridges(between lands: [IsleLand], pitch: Float) -> [IsleBridge] {
        lands.flatMap { land -> [IsleBridge] in
            [true, false].compactMap { alongX in
                let next = alongX ? IslePlot(land.plot.x + 1, land.plot.y) : IslePlot(land.plot.x, land.plot.y + 1)
                guard let other = lands.first(where: { $0.plot == next }) else { return nil }
                let lane = alongX ? laneY : laneX
                // 兩端各踏進草地一點點，但不碰到地塊
                let from = Float(land.shape.edges(alongX: alongX, lane: lane).high) - 2 + 0.58
                let to = pitch + Float(other.shape.edges(alongX: alongX, lane: lane).low) - 2 - 0.58
                let center = position(of: land.plot, pitch: pitch)
                let middle = (from + to) / 2, side = Float(lane - 2)
                return IsleBridge(
                    alongX: alongX,
                    x: center.x + (alongX ? middle : side), z: center.z + (alongX ? side : middle),
                    length: to - from
                )
            }
        }
    }

    /// 鏡頭對準的中心，以及要看到的範圍半徑（以島中心計，不含島本身）。
    public static func framing(_ focus: IsleFocus, plots: [IslePlot], pitch: Float) -> (x: Float, z: Float, reach: Float) {
        if case .plot(let plot) = focus {
            let c = position(of: plot, pitch: pitch)
            return (c.x, c.z, plot == .home ? 0 : 0.9)
        }
        let xs = plots.map { Float($0.x) * pitch }, zs = plots.map { Float($0.y) * pitch }
        guard let minX = xs.min(), let maxX = xs.max(), let minZ = zs.min(), let maxZ = zs.max() else { return (0, 0, 0) }
        let dx = (maxX - minX) / 2, dz = (maxZ - minZ) / 2
        return ((minX + maxX) / 2, (minZ + maxZ) / 2, (dx * dx + dz * dz).squareRoot())
    }
}

/// 擴建規則：每收集 20 棟建築就能再接一座島，最多 3×3 共 9 座。
/// 每座島至少有 24 格，所以永遠在島滿之前就能擴建。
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

    /// 還沒用過的形狀，每座島都不重複。
    public static func openShapes(in world: IsleWorldState) -> [IsleShape] {
        IsleShape.allCases.filter { shape in !world.lands.contains { $0.shape == shape } }
    }

    @discardableResult
    public static func expand(_ world: inout IsleWorldState, at slot: IslePlot, shape: IsleShape) -> Bool {
        guard canExpand(world), openSlots(in: world).contains(slot), openShapes(in: world).contains(shape) else { return false }
        world.lands.append(IsleLand(slot, shape))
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
    var plots: [IslePlot] { lands.map(\.plot) }
    var capacity: Int { lands.reduce(0) { $0 + $1.shape.capacity } }

    func isLand(_ tile: IsleTile) -> Bool { lands.contains { $0.contains(tile) } }

    func building(at tile: IsleTile) -> IsleBuildingInstance? {
        buildings.first { !$0.isInWarehouse && $0.tile == tile }
    }

    func buildings(on plot: IslePlot) -> [IsleBuildingInstance] {
        buildings.filter { !$0.isInWarehouse && $0.tile.plot == plot }
    }

    func plotName(_ plot: IslePlot) -> String {
        guard plot != .home, let land = lands.first(where: { $0.plot == plot }) else { return "主島" }
        return land.shape.title
    }

    /// 例如「主島第 3 排第 2 格」。
    func placeName(_ tile: IsleTile) -> String {
        // 主島只用中間五排，其他島從最外圈開始數
        let first = tile.plot == .home ? 1 : 2
        return "\(plotName(tile.plot))第 \(tile.localY + first) 排第 \(tile.localX + first) 格"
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
