import Foundation

/// 2.5D 的前後順序。多格建築沒有單一的「深度」，要看誰真的擋在誰前面。
/// 佔地互不重疊的矩形沿著同一個視線方向一定排得出先後，所以這裡用拓樸排序，不會有解不開的情形。
public enum IsleDepthOrder {
    public enum Piece: Hashable, Sendable {
        /// 單獨畫的一格地形：高台、樹林、噴泉。
        case terrain(IsleTile)
        /// 建築；`front` 是直角形建築靠前的那一段，蓋在主圖上面。
        case building(UUID, front: Bool)
        /// 人走得到的路面，讓島民知道自己在誰前面。
        case path(IsleTile)
    }

    /// 一塊矩形佔地，以及要在這裡依序畫出來的東西。
    struct Block {
        var minX: Int, maxX: Int, minY: Int, maxY: Int
        var pieces: [Piece]

        init(_ cells: [IsleTile], _ pieces: [Piece]) {
            minX = cells.map(\.x).min() ?? 0
            maxX = cells.map(\.x).max() ?? 0
            minY = cells.map(\.y).min() ?? 0
            maxY = cells.map(\.y).max() ?? 0
            self.pieces = pieces
        }

        /// 畫面上佔的水平範圍，以半格為單位。
        var columns: Range<Int> { (minX - maxY - 1)..<(maxX - minY + 1) }

        /// 畫面上會疊到，而且自己在比較後面。
        func isBehind(_ other: Block) -> Bool {
            guard columns.overlaps(other.columns) else { return false }
            return maxX < other.minX || maxY < other.minY
        }
    }

    /// 由後往前。
    public static func order(buildings: [IsleBuildingInstance], lands: [IsleLand]) -> [Piece] {
        let ground = IsleGroundMap(lands)
        var blocks: [Block] = []
        var standing: Set<IsleTile> = []
        for item in buildings where !item.isInWarehouse {
            let parts = item.footprint.slices(turn: item.turn).map { $0.map { $0 + item.tile } }
            for (index, cells) in parts.enumerated() {
                standing.formUnion(cells)
                let base = cells.sorted { ($0.x + $0.y, $0.x) < ($1.x + $1.y, $1.x) }
                    .filter { IsleTerrain.needsSorting($0, in: ground) }.map(Piece.terrain)
                blocks.append(Block(cells, base + [.building(item.id, front: index > 0)]))
            }
        }
        for tile in lands.flatMap(\.allTiles) where !standing.contains(tile) {
            var pieces: [Piece] = IsleTerrain.needsSorting(tile, in: ground) ? [.terrain(tile)] : []
            if ground.cell(tile)?.ground.isPath ?? false { pieces.append(.path(tile)) }
            if !pieces.isEmpty { blocks.append(Block([tile], pieces)) }
        }
        return sorted(blocks).flatMap(\.pieces)
    }

    static func sorted(_ blocks: [Block]) -> [Block] {
        // 先照大致的遠近排，再把真正被擋住的往前補；同樣的輸入永遠得到同樣的順序
        let rough = blocks.sorted {
            ($0.minX + $0.minY, $0.maxX + $0.maxY, $0.minX) < ($1.minX + $1.minY, $1.maxX + $1.maxY, $1.minX)
        }
        var lanes: [Int: [Int]] = [:]
        for (index, block) in rough.enumerated() {
            for column in block.columns { lanes[column, default: []].append(index) }
        }
        var done = [Bool](repeating: false, count: rough.count)
        var result: [Block] = []
        result.reserveCapacity(rough.count)
        for start in rough.indices where !done[start] {
            var stack: [(index: Int, opened: Bool)] = [(start, false)]
            while let top = stack.popLast() {
                if top.opened {
                    result.append(rough[top.index])
                    continue
                }
                guard !done[top.index] else { continue }
                done[top.index] = true
                stack.append((top.index, true))
                let block = rough[top.index]
                var behind: Set<Int> = []
                for column in block.columns {
                    for other in lanes[column] ?? [] where !done[other] && rough[other].isBehind(block) { behind.insert(other) }
                }
                for other in behind.sorted(by: >) { stack.append((other, false)) }
            }
        }
        return result
    }
}

extension IsleFootprint {
    /// 排前後順序用的矩形，由後往前；只有直角形需要拆成兩塊。
    func slices(turn: Int) -> [[IsleTile]] {
        let cells = cells(turn: turn)
        guard self == .corner, let pivot = cells.first else { return [cells] }
        // 和基準格同一個 y 的兩格一組，剩下的那格一組
        let row = cells.filter { $0.y == pivot.y }, rest = cells.filter { $0.y != pivot.y }
        return (rest.first?.y ?? 0) > pivot.y ? [row, rest] : [rest, row]
    }

    /// 直角形前段的分界：z 大於這個值的部分屬於前段。
    func frontEdge(turn: Int) -> Float? {
        let parts = slices(turn: turn)
        guard parts.count == 2, let first = parts[1].first else { return nil }
        return Float(first.y) - 0.5
    }
}
