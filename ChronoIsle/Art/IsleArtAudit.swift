import Foundation

/// 建築造型的品質檢查：看起來粗糙的模型過不了單元測試。
/// 檢查會造成「破圖」的幾種情形：超出佔地、兩片不同顏色的面完全貼在一起互相閃爍、零件浮在半空中。
enum IsleArtAudit {
    static func problems(in model: IsleModel, footprint: IsleFootprint) -> [String] {
        // 轉動的零件在循環裡的任何時刻都要合格
        let phases: [Float] = model.isAnimated ? [0, 0.13, 0.25, 0.37, 0.5, 0.63, 0.75, 0.87] : [0]
        let poses = phases.map { model.triangles(phase: $0) }
        return bounds(poses, footprint) + flicker(poses[0]) + floating(model)
    }

    // MARK: - 超出佔地

    /// 離地 0.1 以下一定要在自己的格子裡；高處允許稍微外挑，但不能伸進隔壁的建築。
    private static func bounds(_ poses: [[IsleTriangle]], _ footprint: IsleFootprint) -> [String] {
        let cells = footprint.cells
        func outside(_ p: V3) -> Float {
            var best: Float = .greatestFiniteMagnitude
            for cell in cells {
                let dx = max(0, abs(p.x - Float(cell.x)) - 0.5), dz = max(0, abs(p.z - Float(cell.y)) - 0.5)
                best = min(best, max(dx, dz))
            }
            return best
        }
        var worst: Float = 0, at = V3.zero, low: Float = 0, high: Float = 0
        for t in poses.joined() {
            for p in [t.a, t.b, t.c] {
                let gap = outside(p) - (p.y > 0.3 ? 0.03 : 0)
                if gap > worst { (worst, at) = (gap, p) }
                low = min(low, p.y)
                high = max(high, p.y)
            }
        }
        var found: [String] = []
        if worst > 0.002 { found.append("超出佔地 \(text(worst)) @ \(text(at))") }
        if low < -0.08 { found.append("沉到地面下 \(text(low))") }
        let limit: Float = footprint == .single ? 1.95 : 2.3
        if high > limit { found.append("太高 \(text(high))") }
        return found
    }

    // MARK: - 閃爍

    /// 同一個平面上，兩片朝向相同、顏色不同的面互相重疊，3D 畫面就會閃爍。
    private static func flicker(_ triangles: [IsleTriangle]) -> [String] {
        struct Key: Hashable { let axis: Int, slot: Int }
        struct Face { let a: SIMD2<Float>, b: SIMD2<Float>, c: SIMD2<Float>, depth: Float, paint: IslePaint, at: V3 }
        var planes: [Key: [Face]] = [:]
        let near: Float = 0.0012
        for t in triangles where t.na == t.nb && t.nb == t.nc {
            // 朝下的面看不到
            guard t.na.y > -0.5 else { continue }
            for axis in 0..<3 where abs(t.na[axis]) > 0.999 {
                let u = (axis + 1) % 3, v = (axis + 2) % 3
                let depth = t.a[axis], side = t.na[axis] > 0 ? 1 : -1
                let face = Face(
                    a: SIMD2(t.a[u], t.a[v]), b: SIMD2(t.b[u], t.b[v]), c: SIMD2(t.c[u], t.c[v]),
                    depth: depth, paint: t.paint, at: (t.a + t.b + t.c) / 3
                )
                let slot = Int((depth / near).rounded(.down))
                planes[Key(axis: axis * 2 + (side > 0 ? 1 : 0), slot: slot), default: []].append(face)
            }
        }
        func overlap(_ p: Face, _ q: Face) -> Bool {
            // 分離軸：留一點餘裕，只是邊碰邊不算
            let first = [p.a, p.b, p.c], second = [q.a, q.b, q.c]
            for shape in [first, second] {
                for i in 0..<3 {
                    let edge = shape[(i + 1) % 3] - shape[i]
                    let length = (edge.x * edge.x + edge.y * edge.y).squareRoot()
                    guard length > 1e-5 else { return false }
                    let axis = SIMD2(-edge.y, edge.x) / length
                    let a = first.map { $0.x * axis.x + $0.y * axis.y }, b = second.map { $0.x * axis.x + $0.y * axis.y }
                    guard let a0 = a.min(), let a1 = a.max(), let b0 = b.min(), let b1 = b.max() else { return false }
                    if min(a1, b1) - max(a0, b0) < 0.004 { return false }
                }
            }
            return true
        }
        var found: [String] = []
        for (key, faces) in planes {
            let close = faces + (planes[Key(axis: key.axis, slot: key.slot + 1)] ?? [])
            for (i, p) in faces.enumerated() {
                for (j, q) in close.enumerated() where j > i && p.paint != q.paint && abs(p.depth - q.depth) < near && overlap(p, q) {
                    found.append("兩色重疊 @ \(text(p.at)) \(text(V3(p.paint.r, p.paint.g, p.paint.b))) \(text(V3(q.paint.r, q.paint.g, q.paint.b)))")
                    break
                }
            }
        }
        return Array(Set(found)).sorted()
    }

    // MARK: - 漂浮

    /// 每個零件都要一路接到地面。用小方格標出被佔用的空間，再從地面往上找。
    /// 會動的群組本來就可以飄（熱氣球、光環），只檢查固定的部分；但固定零件可以掛在會動的群組上。
    private static func floating(_ model: IsleModel) -> [String] {
        let size: Float = 0.022
        struct Box: Hashable { let x: Int32, y: Int32, z: Int32 }
        var parts: [Box: Int] = [:]
        var parent: [Int] = []
        var grounded: [Bool] = []
        func root(_ i: Int) -> Int {
            var i = i
            while parent[i] != i { parent[i] = parent[parent[i]]; i = parent[i] }
            return i
        }
        func cell(_ p: V3) -> Box {
            Box(x: Int32((p.x / size).rounded(.down)), y: Int32((p.y / size).rounded(.down)), z: Int32((p.z / size).rounded(.down)))
        }
        var samples: [Int: (V3, Float)] = [:]
        for (index, t) in model.triangles().enumerated() {
            let id = parent.count
            parent.append(id)
            grounded.append(index >= model.fixed.count || min(t.a.y, t.b.y, t.c.y) < 0.05)
            let ab = t.b - t.a, ac = t.c - t.a
            let longest = max(isleDot(ab, ab), isleDot(ac, ac), isleDot(t.c - t.b, t.c - t.b)).squareRoot()
            let n = max(1, Int((longest / (size * 0.7)).rounded(.up)))
            samples[id] = ((t.a + t.b + t.c) / 3, longest)
            for i in 0...n {
                for j in 0...(n - i) {
                    let box = cell(t.a + ab * (Float(i) / Float(n)) + ac * (Float(j) / Float(n)))
                    if let other = parts[box] {
                        let a = root(other), b = root(id)
                        if a != b {
                            parent[a] = b
                            grounded[b] = grounded[a] || grounded[b]
                        }
                    } else {
                        parts[box] = id
                    }
                }
            }
        }
        // 相鄰方格視為相連
        for (box, id) in parts {
            for (dx, dy, dz) in [(Int32(1), Int32(0), Int32(0)), (0, 1, 0), (0, 0, 1)] {
                guard let other = parts[Box(x: box.x + dx, y: box.y + dy, z: box.z + dz)] else { continue }
                let a = root(other), b = root(id)
                if a != b {
                    parent[a] = b
                    grounded[b] = grounded[a] || grounded[b]
                }
            }
        }
        var found: [Int: V3] = [:]
        for id in parent.indices where !grounded[root(id)] { found[root(id)] = samples[id]?.0 ?? .zero }
        return found.values.map { "浮在半空 @ \(text($0))" }.sorted()
    }

    private static func text(_ value: Float) -> String { String(format: "%.3f", value) }
    private static func text(_ p: V3) -> String { String(format: "(%.2f, %.2f, %.2f)", p.x, p.y, p.z) }
}
