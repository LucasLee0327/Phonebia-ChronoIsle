import Foundation

/// 建築的輪廓，壓成一列一列的位元。格子大小剛好整除地塊位移，
/// 所以前後兩棟的遮擋可以直接用位元運算，不需要取樣誤差。
public struct IsleSilhouette: Sendable {
    /// 一格輪廓的寬高（點）。
    static let cellWidth: Float = 3
    static let cellHeight: Float = 2.75
    /// 往旁邊、往前、往上一格地塊，輪廓位移的欄數與列數。
    static let columnsPerTile = 11
    static let rowsPerTile = 6
    static let rowsPerLevel = 5

    /// 由下往上，每列最多 64 欄。
    let rows: [UInt64]
    /// 基準格中心左邊有幾欄、下面有幾列。
    let left: Int
    let low: Int
    let area: Int

    init(rows: [UInt64], left: Int, low: Int) {
        self.rows = rows
        self.left = left
        self.low = low
        area = rows.reduce(0) { $0 + $1.nonzeroBitCount }
    }

    /// 最高的一列離地多少，用來比誰比較高。
    var top: Int { (rows.lastIndex { $0 != 0 } ?? 0) - low }

    /// 從等角微縮圖取樣，跟 2.5D 畫面看到的完全一致；3D 預設視角也幾乎相同。
    static func trace(_ instance: IsleBuildingInstance) -> IsleSilhouette {
        let frame = IsleMiniatureRenderer.Frame.covering(instance.footprint.cells(turn: instance.turn))
        let bitmap = IsleMiniatureRenderer.render(
            IsleBlueprints.model(for: instance, time: .day).triangles(), time: .day, frame: frame, scale: 1, footprint: []
        )
        let left = Int(frame.left / cellWidth), low = Int(frame.below / cellHeight)
        let columns = min(64, left + Int(frame.right / cellWidth))
        let rows = (0..<(low + Int(frame.above / cellHeight))).map { row -> UInt64 in
            let up = (Float(row - low) + 0.5) * cellHeight
            let y = Int(frame.above - up)
            guard y >= 0, y < bitmap.height else { return 0 }
            return (0..<columns).reduce(UInt64(0)) { bits, column in
                let x = Int(frame.left + (Float(column - left) + 0.5) * cellWidth)
                guard x >= 0, x < bitmap.width, bitmap.pixels[(y * bitmap.width + x) * 4 + 3] > 128 else { return bits }
                return bits | (1 << UInt64(column))
            }
        }
        return IsleSilhouette(rows: rows, left: left, low: low)
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var traced: [String: IsleSilhouette] = [:]

    /// 同款、同方向的建築只描一次。
    static func of(_ instance: IsleBuildingInstance) -> IsleSilhouette {
        let look = instance.isGiftBox ? "gift\(instance.footprint.rawValue)" : "\(instance.definition.key)|\(instance.isRuined)"
        let key = "\(look)|\(instance.turn)"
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
public enum IsleSightline {
    /// 露出不到這個比例，就算容易被擋住。
    public static let comfortable = 0.6
    /// 兩棟的基準格差這麼多就不可能互相遮到。
    private static let range = 9

    struct Piece {
        let shape: IsleSilhouette
        let footprint: IsleFootprint
        let turn: Int
        var tile: IsleTile
        var level: Int

        init(_ item: IsleBuildingInstance, _ ground: IsleGroundMap) {
            shape = IsleSilhouette.of(item)
            footprint = item.footprint
            turn = item.turn
            tile = item.tile
            level = ground.level(item.tile)
        }

        var cells: [IsleTile] { footprint.cells(turn: turn).map { $0 + tile } }

        func isBehind(_ other: Piece) -> Bool {
            let mine = cells
            return other.cells.contains { b in
                mine.contains { a in
                    let dx = b.x - a.x, dy = b.y - a.y
                    return dx + dy > 0 && abs(dx - dy) < 2
                }
            }
        }
    }

    /// `me` 在 `others` 前面遮擋之後露出的比例（0...1）。
    static func visibility(of me: Piece, among others: [Piece]) -> Double {
        guard me.shape.area > 0 else { return 1 }
        var cover = [UInt64](repeating: 0, count: me.shape.rows.count)
        var touched = false
        for other in others {
            let dx = other.tile.x - me.tile.x, dy = other.tile.y - me.tile.y
            guard abs(dx) <= range, abs(dy) <= range else { continue }
            let shift = (dx - dy) * IsleSilhouette.columnsPerTile + me.shape.left - other.shape.left
            guard abs(shift) < 64 else { continue }
            let drop = (dx + dy) * IsleSilhouette.rowsPerTile - (other.level - me.level) * IsleSilhouette.rowsPerLevel
            let base = other.shape.low - me.shape.low + drop
            guard base < other.shape.rows.count, base > -me.shape.rows.count, me.isBehind(other) else { continue }
            touched = true
            for row in max(0, -base)..<max(0, -base, min(cover.count, other.shape.rows.count - base)) {
                let bits = other.shape.rows[row + base]
                cover[row] |= shift >= 0 ? bits << UInt64(shift) : bits >> UInt64(-shift)
            }
        }
        guard touched else { return 1 }
        var hidden = 0
        for row in cover.indices { hidden += (cover[row] & me.shape.rows[row]).nonzeroBitCount }
        return 1 - Double(hidden) / Double(me.shape.area)
    }

    static func visibility(of index: Int, in pieces: [Piece]) -> Double {
        var others = pieces
        others.remove(at: index)
        return visibility(of: pieces[index], among: others)
    }

    private static func near(_ tile: IsleTile, _ pieces: [Piece], except: Int? = nil) -> [Int] {
        pieces.indices.filter {
            $0 != except && abs(pieces[$0].tile.x - tile.x) <= range && abs(pieces[$0].tile.y - tile.y) <= range
        }
    }

    /// 每棟擺出來的建築各露出多少。
    public static func visibility(of world: IsleWorldState) -> [UUID: Double] {
        let placed = world.placedBuildings, ground = world.ground
        let pieces = placed.map { Piece($0, ground) }
        var result: [UUID: Double] = [:]
        for index in pieces.indices {
            let around = near(pieces[index].tile, pieces, except: index).map { pieces[$0] }
            result[placed[index].id] = visibility(of: pieces[index], among: around)
        }
        return result
    }

    /// 露出太少的建築，最看不到的排前面。
    public static func hidden(in world: IsleWorldState) -> [IsleBuildingInstance] {
        let seen = visibility(of: world)
        return world.placedBuildings
            .filter { (seen[$0.id] ?? 1) < comfortable }
            .sorted { (seen[$0.id] ?? 1) < (seen[$1.id] ?? 1) }
    }

    /// 正要擺放 `carried` 時，點哪些格子放得下，以及放下去好不好看得到。
    public static func hints(for carried: IsleBuildingInstance, in world: IsleWorldState) -> [IsleTile: IsleTileHint] {
        let ground = world.ground
        let others = world.placedBuildings.filter { $0.id != carried.id }
        let taken = Set(others.flatMap(\.cells))
        let base = others.map { Piece($0, ground) }
        let before = base.indices.map { index in
            visibility(of: base[index], among: near(base[index].tile, base, except: index).map { base[$0] })
        }
        var judged: [IsleTile: IsleTileHint] = [:]
        func judge(_ anchor: IsleTile) -> IsleTileHint {
            if let known = judged[anchor] { return known }
            var moved = carried
            moved.tile = anchor
            let me = Piece(moved, ground), around = near(anchor, base)
            var hint = IsleTileHint.clear
            if visibility(of: me, among: around.map { base[$0] }) < comfortable {
                hint = .crowded
            } else {
                for index in around where base[index].isBehind(me) {
                    let after = visibility(of: base[index], among: near(base[index].tile, base, except: index).map { base[$0] } + [me])
                    if after < comfortable, after < before[index] {
                        hint = .crowded
                        break
                    }
                }
            }
            judged[anchor] = hint
            return hint
        }
        var result: [IsleTile: IsleTileHint] = [:]
        for tile in world.lands.flatMap(\.tiles) where !taken.contains(tile) {
            if let anchor = IsleDropEngine.anchor(for: carried, covering: tile, avoiding: taken, on: ground) {
                result[tile] = judge(anchor)
            }
        }
        return result
    }

    // MARK: - 自動整理

    /// 越小越好：被擋得越多，扣分加重，避免犧牲某一棟成全其他棟。
    static func cost(_ pieces: [Piece], beside fixed: [Piece]) -> Double {
        pieces.indices.reduce(0) { sum, index in
            var others = pieces
            others.remove(at: index)
            let hidden = 1 - visibility(of: pieces[index], among: others + fixed)
            return sum + hidden * hidden + (hidden > 1 - comfortable ? hidden : 0)
        }
    }

    /// 重新安排同一塊板塊上的建築，讓每棟都盡量看得到；方向不變。同樣的輸入永遠得到同樣的結果。
    /// 回傳每棟的新位置；結果保證不會比原本更擠，也一定每棟都有地方站。
    public static func arrangement(on land: IsleLand, in world: IsleWorldState) -> [UUID: IsleTile] {
        let ground = world.ground
        let items = world.buildings(on: land.plot)
        guard !items.isEmpty else { return [:] }
        let ids = Set(items.map(\.id))
        let outside = world.placedBuildings.filter { !ids.contains($0.id) }
        let blocked = Set(outside.flatMap(\.cells))
        // 隔壁板塊的建築不動，但會互相遮到，要一起算
        let fixed = outside.filter {
            abs($0.tile.x - land.plot.tile(2, 2).x) <= 3 + range && abs($0.tile.y - land.plot.tile(2, 2).y) <= 3 + range
        }.map { Piece($0, ground) }
        let current = items.map { Piece($0, ground) }
        let spots = land.tiles.sorted { ($0.x + $0.y, $0.x) < ($1.x + $1.y, $1.x) }

        func fits(_ piece: Piece, at tile: IsleTile, _ taken: Set<IsleTile>) -> Bool {
            let cells = piece.footprint.cells(turn: piece.turn).map { $0 + tile }
            return cells.allSatisfy { !taken.contains($0) && !blocked.contains($0) } && ground.accepts(cells)
        }

        // 起點：佔地大的先選，同樣大的讓高的先站後排；找不到位置就放棄這個起點
        func staggered() -> [Piece]? {
            var pieces = current, taken: Set<IsleTile> = []
            let order = items.indices.sorted {
                let a = current[$0], b = current[$1]
                return (-a.footprint.size, -a.shape.top, $0) < (-b.footprint.size, -b.shape.top, $1)
            }
            let spread = spots.filter { ($0.x + $0.y) % 2 == 0 } + spots.filter { ($0.x + $0.y) % 2 != 0 }
            for index in order {
                guard let spot = spread.first(where: { fits(pieces[index], at: $0, taken) }) else { return nil }
                pieces[index].tile = spot
                pieces[index].level = ground.level(spot)
                taken.formUnion(pieces[index].cells)
            }
            return pieces
        }

        func improve(_ start: [Piece]) -> ([Piece], Double) {
            var pieces = start, score = cost(start, beside: fixed)
            for _ in 0..<6 where score > 0 {
                var improved = false
                for index in pieces.indices {
                    let taken = Set(pieces.indices.filter { $0 != index }.flatMap { pieces[$0].cells })
                    for spot in spots where spot != pieces[index].tile {
                        var next = pieces
                        if fits(pieces[index], at: spot, taken) {
                            next[index].tile = spot
                            next[index].level = ground.level(spot)
                        } else if let other = pieces.firstIndex(where: { $0.tile == spot }),
                                  pieces[other].footprint == pieces[index].footprint, pieces[other].turn == pieces[index].turn {
                            (next[index].tile, next[other].tile) = (pieces[other].tile, pieces[index].tile)
                            (next[index].level, next[other].level) = (pieces[other].level, pieces[index].level)
                        } else {
                            continue
                        }
                        let value = cost(next, beside: fixed)
                        if value < score - 1e-9 {
                            pieces = next
                            score = value
                            improved = true
                            break
                        }
                    }
                }
                if !improved { break }
            }
            return (pieces, score)
        }

        var best = improve(current)
        if let other = staggered().map(improve), other.1 < best.1 { best = other }
        var result: [UUID: IsleTile] = [:]
        for (index, item) in items.enumerated() { result[item.id] = best.0[index].tile }
        return result
    }
}
