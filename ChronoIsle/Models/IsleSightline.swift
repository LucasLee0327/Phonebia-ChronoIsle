import Foundation

/// 建築的輪廓，壓成一列一列的位元。格子大小剛好整除地塊位移，
/// 所以前後兩棟的遮擋可以直接用位元運算，不需要取樣誤差。
public struct IsleSilhouette: Sendable {
    /// 一格輪廓的寬高（點）。
    static let cellWidth: Float = 3
    static let cellHeight: Float = 2.75
    static let columns = 28
    /// 腳底（地塊中心）以下保留 8 列、以上 34 列。
    static let rowsBelow = 8
    static let rowCount = 42

    public let rows: [UInt64]
    public let area: Int

    init(rows: [UInt64]) {
        self.rows = rows
        area = rows.reduce(0) { $0 + $1.nonzeroBitCount }
    }

    /// 從等角微縮圖取樣，跟 2.5D 畫面看到的完全一致；3D 預設視角也幾乎相同。
    static func trace(_ instance: IsleBuildingInstance) -> IsleSilhouette {
        let frame = IsleMiniatureRenderer.Frame.building
        let bitmap = IsleMiniatureRenderer.render(
            IsleBlueprints.model(for: instance, time: .day).triangles(), time: .day, scale: 1, contactShadow: false
        )
        let rows = (0..<rowCount).map { row -> UInt64 in
            let up = (Float(row - rowsBelow) + 0.5) * cellHeight
            let y = Int(frame.above - up)
            guard y >= 0, y < bitmap.height else { return 0 }
            return (0..<columns).reduce(UInt64(0)) { bits, column in
                let x = Int((Float(column) + 0.5) * cellWidth)
                guard x < bitmap.width, bitmap.pixels[(y * bitmap.width + x) * 4 + 3] > 128 else { return bits }
                return bits | (1 << UInt64(column))
            }
        }
        return IsleSilhouette(rows: rows)
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var traced: [String: IsleSilhouette] = [:]

    /// 同款建築只描一次。
    static func of(_ instance: IsleBuildingInstance) -> IsleSilhouette {
        let key = instance.isGiftBox ? "gift" : "\(instance.definition.key)|\(instance.isRuined)"
        lock.lock()
        let hit = traced[key]
        lock.unlock()
        if let hit { return hit }
        let made = trace(instance)
        lock.lock()
        traced[key] = made
        lock.unlock()
        return made
    }
}

/// 擺放提示：放在這格好不好看得到。
public enum IsleTileHint: Hashable, Sendable {
    case clear
    /// 自己會被擋住，或會擋住後面的建築。
    case crowded
}

/// 計算「從正面俯視時，每棟建築露出多少」，並據此給提示與自動整理。
/// 不同島之間隔著海，互不遮擋，所以每座島分開算。
public enum IsleSightline {
    /// 露出不到這個比例，就算容易被擋住。
    public static let comfortable = 0.6

    struct Piece {
        let shape: IsleSilhouette
        var x: Int
        var y: Int

        init(_ item: IsleBuildingInstance) {
            shape = IsleSilhouette.of(item)
            x = item.tile.localX
            y = item.tile.localY
        }
    }

    /// `pieces[index]` 露出的比例（0...1）。
    static func visibility(of index: Int, in pieces: [Piece]) -> Double {
        let me = pieces[index]
        guard me.shape.area > 0 else { return 1 }
        var cover = [UInt64](repeating: 0, count: IsleSilhouette.rowCount)
        var touched = false
        for (other, piece) in pieces.enumerated() where other != index {
            let dx = piece.x - me.x, dy = piece.y - me.y
            // 等角視角：x + y 越大越靠前；同一排互不重疊到需要計較
            guard dx + dy > 0 else { continue }
            let shift = (dx - dy) * 11, drop = (dx + dy) * 6
            guard abs(shift) < IsleSilhouette.columns, drop < IsleSilhouette.rowCount else { continue }
            touched = true
            for row in 0..<(IsleSilhouette.rowCount - drop) {
                let bits = piece.shape.rows[row + drop]
                cover[row] |= shift >= 0 ? bits << UInt64(shift) : bits >> UInt64(-shift)
            }
        }
        guard touched else { return 1 }
        var hidden = 0
        for row in 0..<IsleSilhouette.rowCount { hidden += (cover[row] & me.shape.rows[row]).nonzeroBitCount }
        return 1 - Double(hidden) / Double(me.shape.area)
    }

    /// 每棟擺出來的建築各露出多少。
    public static func visibility(of buildings: [IsleBuildingInstance]) -> [UUID: Double] {
        var result: [UUID: Double] = [:]
        for group in Dictionary(grouping: buildings.filter { !$0.isInWarehouse }, by: { $0.tile.plot }).values {
            let pieces = group.map(Piece.init)
            for index in group.indices { result[group[index].id] = visibility(of: index, in: pieces) }
        }
        return result
    }

    /// 露出太少的建築，最看不到的排前面。
    public static func hidden(in buildings: [IsleBuildingInstance]) -> [IsleBuildingInstance] {
        let seen = visibility(of: buildings)
        return buildings
            .filter { (seen[$0.id] ?? 1) < comfortable }
            .sorted { (seen[$0.id] ?? 1) < (seen[$1.id] ?? 1) }
    }

    /// 正要擺放 `carried` 時，每個空格的好壞。
    public static func hints(for carried: IsleBuildingInstance, in world: IsleWorldState) -> [IsleTile: IsleTileHint] {
        var result: [IsleTile: IsleTileHint] = [:]
        for plot in world.plots {
            let others = world.buildings(on: plot).filter { $0.id != carried.id }
            let taken = Set(others.map(\.tile))
            let base = others.map(Piece.init)
            let before = base.indices.map { visibility(of: $0, in: base) }
            for tile in plot.tiles where !taken.contains(tile) {
                var moved = carried
                moved.tile = tile
                let pieces = base + [Piece(moved)]
                let hidesSelf = visibility(of: base.count, in: pieces) < comfortable
                let hidesOther = base.indices.contains {
                    let after = visibility(of: $0, in: pieces)
                    return after < comfortable && after < before[$0]
                }
                result[tile] = hidesSelf || hidesOther ? .crowded : .clear
            }
        }
        return result
    }

    // MARK: - 自動整理

    /// 越小越好：被擋得越多，扣分加重，避免犧牲某一棟成全其他棟。
    static func cost(_ pieces: [Piece]) -> Double {
        pieces.indices.reduce(0) { sum, index in
            let hidden = 1 - visibility(of: index, in: pieces)
            return sum + hidden * hidden + (hidden > 1 - comfortable ? hidden : 0)
        }
    }

    /// 重新安排同一座島上的建築，讓每棟都盡量看得到。同樣的輸入永遠得到同樣的結果。
    /// 回傳每棟的新位置；結果保證不會比原本更擠。
    public static func arrangement(of buildings: [IsleBuildingInstance], on plot: IslePlot) -> [UUID: IsleTile] {
        let size = IsleBuildingCatalog.gridSize
        let items = buildings.prefix(size * size).map { $0 }
        guard !items.isEmpty else { return [:] }
        let current = items.map(Piece.init)

        // 起點一：高的站後排、矮的站前排
        let tall = items.indices.sorted {
            let a = current[$0].shape, b = current[$1].shape
            let ha = a.rows.lastIndex { $0 != 0 } ?? 0, hb = b.rows.lastIndex { $0 != 0 } ?? 0
            return ha != hb ? ha > hb : $0 < $1
        }
        let cells = (0..<(size * size)).map { ($0 % size, $0 / size) }
        // 數量不多時先用棋盤格錯開
        let spread = cells.sorted {
            let a = ($0.0 + $0.1) % 2, b = ($1.0 + $1.1) % 2
            return a != b ? a < b : ($0.0 + $0.1, $0.0) < ($1.0 + $1.1, $1.0)
        }
        let chosen = spread.prefix(items.count).sorted { ($0.0 + $0.1, $0.0) < ($1.0 + $1.1, $1.0) }
        var staggered = current
        for (slot, index) in tall.enumerated() { (staggered[index].x, staggered[index].y) = chosen[slot] }

        var starts = [staggered]
        // 目前的排法若有效（同島、不重疊），也拿來當起點
        let tiles = Set(items.map(\.tile))
        if tiles.count == items.count, tiles.allSatisfy({ $0.plot == plot }) { starts.insert(current, at: 0) }

        let best = starts.map(improve).min { $0.1 < $1.1 }?.0 ?? staggered
        var result: [UUID: IsleTile] = [:]
        for (index, item) in items.enumerated() { result[item.id] = plot.tile(best[index].x, best[index].y) }
        return result
    }

    /// 反覆試著把一棟移到別格（或兩棟對調），有變好就留下，直到沒有更好的動作。
    private static func improve(_ start: [Piece]) -> ([Piece], Double) {
        let size = IsleBuildingCatalog.gridSize
        var pieces = start, score = cost(start)
        for _ in 0..<12 {
            var improved = false
            for index in pieces.indices {
                for cell in 0..<(size * size) {
                    let x = cell % size, y = cell / size
                    guard pieces[index].x != x || pieces[index].y != y else { continue }
                    var next = pieces
                    if let other = pieces.firstIndex(where: { $0.x == x && $0.y == y }) {
                        next[other].x = pieces[index].x
                        next[other].y = pieces[index].y
                    }
                    next[index].x = x
                    next[index].y = y
                    let value = cost(next)
                    if value < score - 1e-9 {
                        pieces = next
                        score = value
                        improved = true
                    }
                }
            }
            if !improved { break }
        }
        return (pieces, score)
    }
}
