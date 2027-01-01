import Foundation

extension IsleModel {
    /// 兩片不同顏色的面剛好在同一個平面上，深度分不出前後，3D 畫面就會閃爍、2.5D 會出現破洞。
    /// 這裡依雕刻順序把後加的那片往外推一點點（約 0.1 公釐等級，看不出來），後加的細節永遠在上面。
    func withoutFlicker() -> IsleModel {
        var out = self
        out.fixed = Self.layered(fixed)
        for i in out.moving.indices { out.moving[i].triangles = Self.layered(moving[i].triangles) }
        return out
    }

    private static let step: Float = 0.0024
    private static let near: Float = 0.0018

    private struct Plane: Hashable {
        let x: Int32, y: Int32, z: Int32, slot: Int32
    }

    private struct Face {
        let corners: [SIMD2<Float>]
        let low: SIMD2<Float>, high: SIMD2<Float>
        let depth: Float
        let paint: IslePaint
    }

    private static func layered(_ source: [IsleTriangle]) -> [IsleTriangle] {
        var result = source
        var planes: [Plane: [Face]] = [:]
        var i = 0
        while i < source.count {
            let first = source[i]
            // 同一個多邊形切出來的三角形連在一起、共用第一個頂點
            var end = i + 1
            while end < source.count, source[end].a == first.a, source[end].na == first.na, source[end].paint == first.paint,
                  source[end].b == source[end - 1].c { end += 1 }
            defer { i = end }
            let n = first.na
            guard n == first.nb, n == first.nc, first.paint.alpha > 0.999, n.y > -0.9 else { continue }
            let u = isleUnit(isleCross(abs(n.y) > 0.9 ? V3(1, 0, 0) : V3(0, 1, 0), n)), v = isleCross(n, u)
            var corners = [flat(first.a, u, v), flat(first.b, u, v)]
            for k in i..<end { corners.append(flat(source[k].c, u, v)) }
            var low = corners[0], high = corners[0]
            for p in corners {
                low = SIMD2(min(low.x, p.x), min(low.y, p.y))
                high = SIMD2(max(high.x, p.x), max(high.y, p.y))
            }
            guard high.x - low.x > 0.003, high.y - low.y > 0.003 else { continue }
            var push: Float = 0
            let depth = isleDot(first.a, n)
            var tries = 0
            search: while tries < 12 {
                tries += 1
                let face = Face(corners: corners, low: low, high: high, depth: depth + push, paint: first.paint)
                let slot = Int32((face.depth / near).rounded(.down))
                for other in [slot, slot - 1, slot + 1] {
                    for q in planes[key(n, other)] ?? [] where q.paint != face.paint && abs(q.depth - face.depth) < near && overlaps(q, face) {
                        push += step
                        continue search
                    }
                }
                planes[key(n, slot), default: []].append(face)
                break
            }
            guard push > 0 else { continue }
            let shift = IsleTransform(offset: n * push)
            for k in i..<end { result[k] = shift.apply(source[k]) }
        }
        return result
    }

    private static func key(_ n: V3, _ slot: Int32) -> Plane {
        Plane(x: Int32((n.x * 200).rounded()), y: Int32((n.y * 200).rounded()), z: Int32((n.z * 200).rounded()), slot: slot)
    }

    private static func flat(_ p: V3, _ u: V3, _ v: V3) -> SIMD2<Float> { SIMD2(isleDot(p, u), isleDot(p, v)) }

    /// 兩個凸多邊形有沒有真的重疊（只是邊碰邊不算）。
    private static func overlaps(_ p: Face, _ q: Face) -> Bool {
        let gap: Float = 0.002
        guard min(p.high.x, q.high.x) - max(p.low.x, q.low.x) > gap, min(p.high.y, q.high.y) - max(p.low.y, q.low.y) > gap else { return false }
        for shape in [p.corners, q.corners] {
            for i in shape.indices {
                let edge = shape[(i + 1) % shape.count] - shape[i]
                let length = (edge.x * edge.x + edge.y * edge.y).squareRoot()
                guard length > 1e-5 else { continue }
                let ax = -edge.y / length, ay = edge.x / length
                var a0 = Float.greatestFiniteMagnitude, a1 = -Float.greatestFiniteMagnitude, b0 = a0, b1 = a1
                for c in p.corners { let d = c.x * ax + c.y * ay; a0 = min(a0, d); a1 = max(a1, d) }
                for c in q.corners { let d = c.x * ax + c.y * ay; b0 = min(b0, d); b1 = max(b1, d) }
                if min(a1, b1) - max(a0, b0) < gap { return false }
            }
        }
        return true
    }
}
