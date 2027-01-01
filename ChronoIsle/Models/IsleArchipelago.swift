import Foundation

/// 整座島共用的地塊座標。主島中央是 (0...4, 0...4)，每往外一塊加減 7，可以是負數。
public struct IsleTile: Hashable, Codable, Sendable {
    public var x: Int
    public var y: Int

    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    /// 這格屬於哪一塊板塊。
    public var plot: IslePlot { IslePlot(Self.block(x), Self.block(y)) }
    /// 在自己那塊上的位置（-1...5，正中央是 2）。
    public var localX: Int { x - plot.x * IslePlate.span }
    public var localY: Int { y - plot.y * IslePlate.span }

    private static func block(_ value: Int) -> Int {
        Int((Double(value - IslePlate.localRange.lowerBound) / Double(IslePlate.span)).rounded(.down))
    }

    var neighbors: [IsleTile] { [IsleTile(x + 1, y), IsleTile(x, y + 1), IsleTile(x - 1, y), IsleTile(x, y - 1)] }
}

/// 板塊的位置，以「塊」為單位；主島是 (0, 0)。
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
        IsleTile(x * IslePlate.span + localX, y * IslePlate.span + localY)
    }
}

/// 一塊已開墾的土地：在哪裡、哪一款地形、轉了幾個 90 度。
public struct IsleLand: Hashable, Codable, Sendable, Identifiable {
    public var plot: IslePlot
    public var plate: IslePlate
    public var turn: Int
    public var id: String { plot.id }

    public init(_ plot: IslePlot, _ plate: IslePlate, turn: Int = 0) {
        self.plot = plot
        self.plate = plate
        self.turn = ((turn % 4) + 4) % 4
    }

    public static let home = IsleLand(.home, .home)

    private enum CodingKeys: String, CodingKey { case plot, plate, turn, shape }

    /// 舊紀錄只有 `shape`；較新版本才有的款式認不得時用鏡湖代替，不讓整份紀錄讀取失敗。
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let plot = try c.decode(IslePlot.self, forKey: .plot)
        let turn = try c.decodeIfPresent(Int.self, forKey: .turn) ?? 0
        if let name = try c.decodeIfPresent(String.self, forKey: .plate) {
            self.init(plot, IslePlate(rawValue: name) ?? .mirrorLake, turn: turn)
        } else {
            self.init(plot, .replacing(shape: try c.decodeIfPresent(String.self, forKey: .shape) ?? ""))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(plot, forKey: .plot)
        try c.encode(plate.rawValue, forKey: .plate)
        try c.encode(turn, forKey: .turn)
    }

    func cell(_ tile: IsleTile) -> IslePlate.Cell? {
        tile.plot == plot ? plate.cell(tile.localX, tile.localY, turn: turn) : nil
    }

    /// 全部 49 格，由後往前。
    public var allTiles: [IsleTile] {
        IslePlate.localRange.flatMap { y in IslePlate.localRange.map { plot.tile($0, y) } }
    }

    /// 可以蓋房子的格子，由後往前。
    public var tiles: [IsleTile] { allTiles.filter { cell($0)?.ground.isBuildable ?? false } }
}

/// 鏡頭正在看哪裡。
public enum IsleFocus: Hashable, Sendable {
    case plot(IslePlot)
    case all
}

/// 整座島的地面，查詢任何一格用；板塊無縫相接，所以道路、河流與高低差都要跨板塊看。
public struct IsleGroundMap: Sendable {
    private let lands: [IslePlot: IsleLand]

    public init(_ lands: [IsleLand]) {
        self.lands = Dictionary(lands.map { ($0.plot, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func land(at tile: IsleTile) -> IsleLand? { lands[tile.plot] }
    func owns(_ plot: IslePlot) -> Bool { lands[plot] != nil }
    func cell(_ tile: IsleTile) -> IslePlate.Cell? { lands[tile.plot]?.cell(tile) }
    public func isBuildable(_ tile: IsleTile) -> Bool { cell(tile)?.ground.isBuildable ?? false }
    public func level(_ tile: IsleTile) -> Int { cell(tile)?.level ?? 0 }

    /// 這些格子能不能蓋同一棟：都要能蓋，而且一樣高。
    public func accepts(_ cells: [IsleTile]) -> Bool {
        guard let first = cells.first else { return false }
        let height = level(first)
        return cells.allSatisfy { isBuildable($0) && level($0) == height }
    }
}

public enum IsleGeometry {
    /// 一層高台的高度。換算成 2.5D 剛好是視線分析的 5 列。
    public static let levelHeight: Float = 0.3274

    public static func position(of tile: IsleTile) -> (x: Float, z: Float) { (Float(tile.x) - 2, Float(tile.y) - 2) }

    public static func position(of plot: IslePlot) -> (x: Float, z: Float) {
        (Float(plot.x * IslePlate.span), Float(plot.y * IslePlate.span))
    }

    /// 世界座標換回地塊（不管有沒有開墾）；數字離譜時回傳 nil。
    public static func tile(atX x: Float, z: Float) -> IsleTile? {
        guard x.isFinite, z.isFinite, abs(x) < 10000, abs(z) < 10000 else { return nil }
        return IsleTile(Int((x + 2).rounded()), Int((z + 2).rounded()))
    }

    /// 鏡頭對準的中心，以及要看到的範圍半徑（以板塊中心計，不含板塊本身）。
    public static func framing(_ focus: IsleFocus, plots: [IslePlot]) -> (x: Float, z: Float, reach: Float) {
        if case .plot(let plot) = focus {
            let c = position(of: plot)
            return (c.x, c.z, 0)
        }
        let spots = plots.map(position(of:))
        let xs = spots.map(\.x), zs = spots.map(\.z)
        guard let minX = xs.min(), let maxX = xs.max(), let minZ = zs.min(), let maxZ = zs.max() else { return (0, 0, 0) }
        let dx = (maxX - minX) / 2, dz = (maxZ - minZ) / 2
        return ((minX + maxX) / 2, (minZ + maxZ) / 2, (dx * dx + dz * dz).squareRoot())
    }
}

/// 擴建規則：累計開箱達到門檻就多一塊地；每集滿一個系列再送一塊。
public enum IsleExpansion {
    /// 前幾塊的累計開箱門檻；之後每 `steadyStep` 棟一塊。
    /// 每塊平均約 31 格可蓋，平均一棟不到 2 格，所以土地用完之前一定能再擴建。
    static let openingSteps = [8, 18, 30, 44, 60]
    static let steadyStep = 14
    /// 手機畫得動的上限。
    public static let maxPlots = 36
    /// 防止壞掉的備份把座標撐爆。
    static let reach = 40

    /// 累計開箱數；清空島嶼或收進倉庫都不會讓進度倒退。
    public static func collectedCount(in world: IsleWorldState) -> Int {
        max(world.totalGiftsUnboxed, world.buildings.filter { !$0.isGiftBox }.count)
    }

    /// 靠開箱得到第 `n` 塊新地（從 1 開始）需要的累計數。
    public static func threshold(_ n: Int) -> Int {
        guard n > 0 else { return 0 }
        if n <= openingSteps.count { return openingSteps[n - 1] }
        return (openingSteps.last ?? 0) + (n - openingSteps.count) * steadyStep
    }

    /// 收集齊全的系列數，每個送一塊地。
    public static func bonusPlots(in world: IsleWorldState) -> Int {
        IsleSeries.allCases.filter { $0.isComplete(in: world.discoveredKeys) }.count
    }

    /// 下一塊地需要的累計開箱數；系列獎勵還沒用完時是 0。
    public static func requiredCount(in world: IsleWorldState) -> Int {
        threshold(world.lands.count - bonusPlots(in: world))
    }

    public static func remainingCount(in world: IsleWorldState) -> Int {
        max(0, requiredCount(in: world) - collectedCount(in: world))
    }

    /// 朝下一塊地的進度（0...1），從上一個門檻算起。
    public static func progress(in world: IsleWorldState) -> Double {
        let next = requiredCount(in: world), last = threshold(world.lands.count - bonusPlots(in: world) - 1)
        guard next > last else { return 1 }
        return min(1, max(0, Double(collectedCount(in: world) - last) / Double(next - last)))
    }

    public static func isComplete(_ world: IsleWorldState) -> Bool { world.lands.count >= maxPlots }

    public static func canExpand(_ world: IsleWorldState) -> Bool {
        !isComplete(world) && remainingCount(in: world) == 0
    }

    /// 可以接新板塊的位置：緊鄰現有板塊的上下左右。
    public static func openSlots(in world: IsleWorldState) -> [IslePlot] {
        var seen = Set(world.plots)
        return world.plots.flatMap(\.neighbors).filter { seen.insert($0).inserted }
    }

    /// 這次的三個選項。沒用過的款式優先；擴建之前重開幾次都一樣。
    public static func offers(in world: IsleWorldState) -> [IslePlate] {
        let used = Set(world.lands.map(\.plate))
        func rank(_ plate: IslePlate) -> Float {
            let index = IslePlate.choices.firstIndex(of: plate) ?? 0
            return IsleScenery.noise(index + world.lands.count * 31, world.offerSeed)
        }
        let fresh = IslePlate.choices.filter { !used.contains($0) }.sorted { rank($0) < rank($1) }
        let again = IslePlate.choices.filter { used.contains($0) }.sorted { rank($0) < rank($1) }
        // 三個選項盡量來自不同生態，選起來才有差別
        var picks: [IslePlate] = []
        for plate in fresh where picks.count < 3 && !picks.contains(where: { $0.biome == plate.biome }) { picks.append(plate) }
        for plate in fresh + again where picks.count < 3 && !picks.contains(plate) { picks.append(plate) }
        return picks
    }

    @discardableResult
    public static func expand(_ world: inout IsleWorldState, at slot: IslePlot, plate: IslePlate, turn: Int = 0) -> Bool {
        guard canExpand(world), openSlots(in: world).contains(slot), offers(in: world).contains(plate) else { return false }
        world.lands.append(IsleLand(slot, plate, turn: turn))
        return true
    }
}

public extension IsleBuildingInstance {
    /// 基準格。多格建築從這裡往外延伸，旋轉也以它為軸。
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
    var ground: IsleGroundMap { IsleGroundMap(lands) }
    var capacity: Int { lands.reduce(0) { $0 + $1.plate.capacity } }
    /// 已經被建築蓋住的格數。
    var usedTiles: Int { placedBuildings.reduce(0) { $0 + $1.footprint.size } }

    /// 每一格上面是哪一棟。
    var occupancy: [IsleTile: UUID] {
        var result: [IsleTile: UUID] = [:]
        for item in buildings where !item.isInWarehouse {
            for cell in item.cells { result[cell] = item.id }
        }
        return result
    }

    func building(at tile: IsleTile) -> IsleBuildingInstance? {
        buildings.first { !$0.isInWarehouse && $0.cells.contains(tile) }
    }

    /// 基準格在這塊板塊上的建築。
    func buildings(on plot: IslePlot) -> [IsleBuildingInstance] {
        buildings.filter { !$0.isInWarehouse && $0.tile.plot == plot }
    }

    /// 同款板塊重複出現時加上編號，選單才分得出來。
    func plotName(_ plot: IslePlot) -> String {
        guard let index = lands.firstIndex(where: { $0.plot == plot }) else { return IslePlate.home.title }
        let plate = lands[index].plate
        let order = lands[...index].filter { $0.plate == plate }.count
        return order > 1 ? "\(plate.title) \(order)" : plate.title
    }

    /// 例如「初心原第 3 排第 2 格」。
    func placeName(_ tile: IsleTile) -> String {
        "\(plotName(tile.plot))第 \(tile.localY + 2) 排第 \(tile.localX + 2) 格"
    }

    /// 打開首頁時先看最近落成的那塊。
    var latestPlot: IslePlot {
        let plot = buildings.last { !$0.isInWarehouse }?.tile.plot ?? .home
        return plots.contains(plot) ? plot : .home
    }

    /// 選過的板塊若已不存在（例如還原了舊備份），退回預設。
    func resolvedFocus(_ focus: IsleFocus?) -> IsleFocus {
        switch focus {
        case .all?: return plots.count > 1 ? .all : .plot(.home)
        case .plot(let plot)? where plots.contains(plot): return .plot(plot)
        default: return .plot(latestPlot)
        }
    }

    /// 讓每棟建築都站在合法的位置：地形改版、壞掉的備份都靠這裡修正。
    /// 先保留原位沒問題的；有衝突的移到最近的空位，真的放不下才收進倉庫。絕不刪除任何一棟。
    mutating func settle() {
        let ground = self.ground
        var taken: Set<IsleTile> = []
        var displaced: [Int] = []
        for index in buildings.indices where !buildings[index].isInWarehouse {
            let cells = buildings[index].cells
            if ground.accepts(cells), taken.isDisjoint(with: cells) {
                taken.formUnion(cells)
            } else {
                displaced.append(index)
            }
        }
        for index in displaced {
            let item = buildings[index], home = item.tile
            var best: (distance: Int, tile: IsleTile, turn: Int)?
            for tile in lands.flatMap(\.tiles) where !taken.contains(tile) {
                let distance = abs(tile.x - home.x) + abs(tile.y - home.y)
                if let best, best.distance <= distance { continue }
                for step in 0..<4 {
                    let turn = (item.turn + step) % 4, cells = item.cells(at: tile, turn: turn)
                    guard ground.accepts(cells), taken.isDisjoint(with: cells) else { continue }
                    best = (distance, tile, turn)
                    break
                }
            }
            if let best {
                buildings[index].tile = best.tile
                buildings[index].turn = best.turn
                taken.formUnion(buildings[index].cells)
            } else {
                buildings[index].isInWarehouse = true
            }
        }
    }
}
