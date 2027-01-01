import Foundation

/// 建築藍圖共用的幾何工具：純 Swift、不依賴 SceneKit / SpriteKit。
/// 單位與 3D 島嶼相同：一格地塊 = 1.0，y 朝上，鏡頭從 +x、+z 方向俯視（正面是 +z，右側面是 +x）。
public typealias V3 = SIMD3<Float>

public struct IslePaint: Hashable, Sendable {
    public enum Finish: Hashable, Sendable {
        case matte, gloss, metal
    }

    public var r: Float
    public var g: Float
    public var b: Float
    /// 小於 1 視為玻璃／水／光束等透明材質。
    public var alpha: Float = 1
    /// 自發光強度 0...1（窗戶、燈籠、螢幕）。
    public var glow: Float = 0
    public var finish: Finish = .matte

    public init(_ r: Float, _ g: Float, _ b: Float, alpha: Float = 1, glow: Float = 0, finish: Finish = .matte) {
        self.r = r
        self.g = g
        self.b = b
        self.alpha = alpha
        self.glow = glow
        self.finish = finish
    }

    public init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)).scanHexInt64(&value)
        self.init(
            Float((value >> 16) & 0xFF) / 255,
            Float((value >> 8) & 0xFF) / 255,
            Float(value & 0xFF) / 255
        )
    }

    public func glowing(_ amount: Float) -> IslePaint {
        var copy = self
        copy.glow = max(0, min(1, amount))
        return copy
    }

    /// 兩色各半混合，保留自己的質感。
    public func mixed(_ other: IslePaint, _ amount: Float = 0.5) -> IslePaint {
        var paint = self
        paint.r += (other.r - r) * amount
        paint.g += (other.g - g) * amount
        paint.b += (other.b - b) * amount
        return paint
    }

    public func faded(_ newAlpha: Float) -> IslePaint {
        var copy = self
        copy.alpha = newAlpha
        return copy
    }

    public func finished(_ newFinish: Finish) -> IslePaint {
        var copy = self
        copy.finish = newFinish
        return copy
    }

    /// 正值提亮、負值壓暗（-1...1）。
    public func shade(_ amount: Float) -> IslePaint {
        var copy = self
        func mix(_ c: Float) -> Float { amount >= 0 ? c + (1 - c) * amount : c * (1 + amount) }
        copy.r = mix(r)
        copy.g = mix(g)
        copy.b = mix(b)
        return copy
    }
}

public struct IsleTriangle: Sendable {
    public var a: V3, b: V3, c: V3
    public var na: V3, nb: V3, nc: V3
    public var paint: IslePaint
}

/// 會動的零件。所有動作共用同一個循環長度，讓 2.5D 能用少量影格無縫播放。
public enum IsleMotion: Hashable, Sendable {
    /// 繞軸旋轉；`symmetry` 是幾重對稱（四葉風車 = 4），一個循環只需轉 360/symmetry 度。
    case spinY(symmetry: Int)
    case spinZ(symmetry: Int)
    case bob(height: Float)
    /// 繞 y 軸左右擺動（天文台圓頂掃視夜空）。
    case sway(angle: Float)
    /// 沿著垂直圓周移動但保持直立（摩天輪車廂）。一個循環走 360/symmetry 度。
    case orbitZ(radius: Float, start: Float, symmetry: Int)
}

public struct IsleMovingPart: Sendable {
    public var pivot: V3
    public var motion: IsleMotion
    /// 頂點座標相對於 `pivot`。
    public var triangles: [IsleTriangle]
    /// 建築轉向後，零件連同轉軸一起轉了多少（弧度）。
    public var yaw: Float = 0
}

public struct IsleModel: Sendable {
    public var fixed: [IsleTriangle] = []
    public var moving: [IsleMovingPart] = []
    /// 動畫循環秒數。
    public var loopSeconds: Double = 4
    /// 煙／蒸氣出口。
    public var smoke: [V3] = []
    /// 燈塔光束的燈室位置；由各渲染器自行畫光束。
    public var beacon: V3?

    public var isAnimated: Bool { !moving.isEmpty }

    /// 只有上下浮動：2.5D 用兩層圖就能滑順播放，不必逐格繪製。
    public var bobHeight: Float? {
        guard let first = moving.first, case .bob(let height) = first.motion else { return nil }
        return moving.allSatisfy { $0.motion == first.motion } ? height : nil
    }

    /// 前後半循環互為鏡像，只需要畫一半影格再倒著播。
    public var isPalindrome: Bool {
        moving.allSatisfy {
            switch $0.motion {
            case .bob, .sway: return true
            case .spinY, .spinZ, .orbitZ: return false
            }
        }
    }

    /// 把動畫定格在循環的 `phase`（0..<1），回傳攤平後的三角形。
    public func triangles(phase: Float = 0) -> [IsleTriangle] {
        var all = fixed
        for part in moving {
            var transform: IsleTransform
            switch part.motion {
            case .spinY(let symmetry):
                transform = IsleTransform(yaw: 2 * .pi / Float(max(1, symmetry)) * phase)
            case .spinZ(let symmetry):
                transform = IsleTransform(roll: 2 * .pi / Float(max(1, symmetry)) * phase)
            case .bob(let height):
                let lift = height * 0.5 * (1 - cos(2 * .pi * phase))
                transform = IsleTransform(offset: V3(0, lift, 0))
            case .sway(let angle):
                transform = IsleTransform(yaw: -angle * cos(2 * .pi * phase))
            case .orbitZ(let radius, let start, let symmetry):
                let a = start + 2 * .pi / Float(max(1, symmetry)) * phase
                transform = IsleTransform(offset: V3(cos(a), sin(a), 0) * radius)
            }
            let whole = IsleTransform(offset: part.pivot, yaw: part.yaw)
            all.append(contentsOf: part.triangles.map { whole.apply(transform.apply($0)) })
        }
        return all
    }

    /// 以基準格為軸，轉 `turn` 個 90 度。
    public func turned(_ turn: Int) -> IsleModel {
        let quarter = ((turn % 4) + 4) % 4
        guard quarter != 0 else { return self }
        let spin = IsleTransform(yaw: Float(quarter) * .pi / 2)
        var out = self
        out.fixed = fixed.map(spin.apply)
        for i in out.moving.indices {
            out.moving[i].pivot = spin.point(moving[i].pivot)
            out.moving[i].yaw += Float(quarter) * .pi / 2
        }
        out.smoke = smoke.map(spin.point)
        out.beacon = beacon.map(spin.point)
        return out
    }
}

public struct IsleTransform: Sendable {
    var offset: V3
    var col0: V3
    var col1: V3
    var col2: V3

    /// 旋轉順序：先 roll(z)、再 pitch(x)、最後 yaw(y)。
    public init(offset: V3 = .zero, yaw: Float = 0, pitch: Float = 0, roll: Float = 0) {
        self.offset = offset
        func rotate(_ v: V3) -> V3 {
            let a = V3(v.x * cos(roll) - v.y * sin(roll), v.x * sin(roll) + v.y * cos(roll), v.z)
            let b = V3(a.x, a.y * cos(pitch) - a.z * sin(pitch), a.y * sin(pitch) + a.z * cos(pitch))
            return V3(b.x * cos(yaw) + b.z * sin(yaw), b.y, -b.x * sin(yaw) + b.z * cos(yaw))
        }
        col0 = rotate(V3(1, 0, 0))
        col1 = rotate(V3(0, 1, 0))
        col2 = rotate(V3(0, 0, 1))
    }

    func direction(_ v: V3) -> V3 { col0 * v.x + col1 * v.y + col2 * v.z }
    func point(_ v: V3) -> V3 { direction(v) + offset }

    func apply(_ t: IsleTriangle) -> IsleTriangle {
        IsleTriangle(
            a: point(t.a), b: point(t.b), c: point(t.c),
            na: direction(t.na), nb: direction(t.nb), nc: direction(t.nc),
            paint: t.paint
        )
    }
}

@inline(__always) func isleDot(_ a: V3, _ b: V3) -> Float { a.x * b.x + a.y * b.y + a.z * b.z }
@inline(__always) func isleCross(_ a: V3, _ b: V3) -> V3 {
    V3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}
@inline(__always) func isleUnit(_ v: V3) -> V3 {
    let length = isleDot(v, v).squareRoot()
    return length > 1e-7 ? v / length : V3(0, 1, 0)
}

/// 用積木般的指令堆出模型。所有形狀的 y 都是「底部高度」，球體除外（球心）。
public final class IsleSculptor {
    public private(set) var model = IsleModel()
    private var stack: [IsleTransform] = []
    private var movingIndex: Int?
    /// 多格建築的模型以佔地中心為原點來雕，輸出時再平移到基準格。
    private let origin: V3

    public init(origin: V3 = .zero) { self.origin = origin }

    public func setLoop(_ seconds: Double) { model.loopSeconds = seconds }
    public func smoke(_ x: Float, _ y: Float, _ z: Float) { model.smoke.append(V3(x, y, z) + origin) }
    public func beacon(_ x: Float, _ y: Float, _ z: Float) { model.beacon = V3(x, y, z) + origin }

    /// 在區域座標中雕刻。
    public func at(
        _ x: Float, _ y: Float, _ z: Float,
        yaw: Float = 0, pitch: Float = 0, roll: Float = 0,
        _ body: () -> Void
    ) {
        stack.append(IsleTransform(offset: V3(x, y, z), yaw: yaw, pitch: pitch, roll: roll))
        body()
        stack.removeLast()
    }

    /// 會動的群組；內部座標以 pivot 為原點。不可巢狀，也不可放在 `at` 裡面。
    public func moving(_ motion: IsleMotion, _ x: Float, _ y: Float, _ z: Float, _ body: () -> Void) {
        model.moving.append(IsleMovingPart(pivot: V3(x, y, z) + origin, motion: motion, triangles: []))
        movingIndex = model.moving.count - 1
        body()
        movingIndex = nil
    }

    // MARK: - Primitives

    func emit(_ t: IsleTriangle) {
        var out = t
        for transform in stack.reversed() { out = transform.apply(out) }
        if let movingIndex {
            model.moving[movingIndex].triangles.append(out)
        } else {
            let shift = IsleTransform(offset: origin)
            model.fixed.append(origin == .zero ? out : shift.apply(out))
        }
    }

    /// 平面多邊形（逆時針為正面）。
    public func polygon(_ points: [V3], _ paint: IslePaint) {
        guard points.count >= 3 else { return }
        var normal = V3.zero
        for i in 0..<points.count {
            normal += isleCross(points[i], points[(i + 1) % points.count])
        }
        normal = isleUnit(normal)
        for i in 1..<(points.count - 1) {
            emit(IsleTriangle(
                a: points[0], b: points[i], c: points[i + 1],
                na: normal, nb: normal, nc: normal, paint: paint
            ))
        }
    }

    public func box(
        _ w: Float, _ h: Float, _ d: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, bevel: Float = 0.012
    ) {
        let b = min(bevel, min(w, min(h, d)) * 0.3)
        let hx = w / 2, hz = d / 2
        let center = V3(x, y + h / 2, z)
        let half = V3(hx, h / 2, hz)
        let axes: [(Int, Int, Int)] = [(0, 1, 2), (1, 2, 0), (2, 0, 1)]
        // 六個面，內縮 b
        for (n, u, v) in axes {
            for side in [Float(1), Float(-1)] {
                var corners: [V3] = []
                for (su, sv) in [(Float(-1), Float(-1)), (1, -1), (1, 1), (-1, 1)] {
                    var p = V3.zero
                    p[n] = side * half[n]
                    p[u] = su * (half[u] - b)
                    p[v] = sv * (half[v] - b)
                    corners.append(center + p)
                }
                polygon(side > 0 ? corners : corners.reversed(), paint)
            }
        }
        guard b > 0.0005 else { return }
        // 十二條倒角邊
        for (n, u, v) in axes {
            for su in [Float(1), Float(-1)] {
                for sv in [Float(1), Float(-1)] {
                    func p(_ along: Float, _ onU: Bool) -> V3 {
                        var q = V3.zero
                        q[n] = along * (half[n] - b)
                        q[u] = su * (onU ? half[u] : half[u] - b)
                        q[v] = sv * (onU ? half[v] - b : half[v])
                        return center + q
                    }
                    let quad = [p(-1, true), p(1, true), p(1, false), p(-1, false)]
                    polygon(su * sv > 0 ? quad.reversed() : quad, paint)
                }
            }
        }
    }

    /// 圓柱／圓錐／截錐，法線平滑。
    public func cone(
        _ bottomR: Float, _ topR: Float, _ h: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, seg: Int = 18
    ) {
        let slope = (bottomR - topR) / max(h, 0.0001)
        func ring(_ i: Int) -> (V3, V3) {
            let a = Float(i) / Float(seg) * 2 * .pi
            let dir = V3(cos(a), 0, sin(a))
            return (dir, isleUnit(dir + V3(0, slope, 0)))
        }
        let base = V3(x, y, z)
        for i in 0..<seg {
            let (d0, n0) = ring(i)
            let (d1, n1) = ring(i + 1)
            let b0 = base + d0 * bottomR, b1 = base + d1 * bottomR
            let t0 = base + d0 * topR + V3(0, h, 0), t1 = base + d1 * topR + V3(0, h, 0)
            emit(IsleTriangle(a: b1, b: b0, c: t0, na: n1, nb: n0, nc: n0, paint: paint))
            if topR > 0.0005 {
                emit(IsleTriangle(a: b1, b: t0, c: t1, na: n1, nb: n0, nc: n1, paint: paint))
            }
        }
        if topR > 0.0005 {
            polygon((0..<seg).reversed().map { base + ring($0).0 * topR + V3(0, h, 0) }, paint)
        }
        polygon((0..<seg).map { base + ring($0).0 * bottomR }, paint)
    }

    public func cyl(
        _ r: Float, _ h: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, seg: Int = 18
    ) {
        cone(r, r, h, x, y, z, paint, seg: seg)
    }

    /// 橢球；`from`/`to` 可只取上半球（0...1 為由下到上）。
    public func ball(
        _ r: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint,
        sx: Float = 1, sy: Float = 1, sz: Float = 1,
        from: Float = 0, to: Float = 1, seg: Int = 14
    ) {
        let rows = max(4, seg / 2)
        let scale = V3(sx * r, sy * r, sz * r)
        let center = V3(x, y, z)
        func vertex(_ i: Int, _ j: Int) -> (V3, V3) {
            let t = from + (to - from) * Float(j) / Float(rows)
            let phi = (t - 0.5) * .pi
            let a = Float(i) / Float(seg) * 2 * .pi
            let n = V3(cos(phi) * cos(a), sin(phi), cos(phi) * sin(a))
            return (center + n * scale, isleUnit(n / V3(sx, sy, sz)))
        }
        for j in 0..<rows {
            for i in 0..<seg {
                let (p00, n00) = vertex(i, j), (p10, n10) = vertex(i + 1, j)
                let (p01, n01) = vertex(i, j + 1), (p11, n11) = vertex(i + 1, j + 1)
                emit(IsleTriangle(a: p10, b: p00, c: p01, na: n10, nb: n00, nc: n01, paint: paint))
                emit(IsleTriangle(a: p10, b: p01, c: p11, na: n10, nb: n01, nc: n11, paint: paint))
            }
        }
    }

    /// 四角錐台：屋頂、台基、塔尖都用它。`top` 是頂面相對底面的比例。
    public func hip(
        _ w: Float, _ h: Float, _ d: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, topW: Float = 0, topD: Float = 0
    ) {
        let base = V3(x, y, z)
        func corner(_ sx: Float, _ sz: Float, _ top: Bool) -> V3 {
            top ? base + V3(sx * w * topW / 2, h, sz * d * topD / 2) : base + V3(sx * w / 2, 0, sz * d / 2)
        }
        let order: [(Float, Float)] = [(-1, 1), (1, 1), (1, -1), (-1, -1)]
        for i in 0..<4 {
            let p = order[i], q = order[(i + 1) % 4]
            polygon([corner(p.0, p.1, false), corner(q.0, q.1, false), corner(q.0, q.1, true), corner(p.0, p.1, true)], paint)
        }
        if topW > 0 && topD > 0 { polygon(order.map { corner($0.0, $0.1, true) }, paint) }
        polygon(order.reversed().map { corner($0.0, $0.1, false) }, paint)
    }

    /// 人字屋頂，屋脊沿 x 軸（`alongZ` 則沿 z 軸，三角山牆朝正面）。
    public func gable(
        _ w: Float, _ h: Float, _ d: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, wall: IslePaint? = nil, alongZ: Bool = false
    ) {
        let base = V3(x, y, z)
        let along = (alongZ ? d : w) / 2, across = (alongZ ? w : d) / 2
        func p(_ s: Float, _ t: Float, _ up: Float) -> V3 {
            alongZ ? base + V3(t * across, up * h, s * along) : base + V3(s * along, up * h, t * across)
        }
        func quad(_ points: [V3], _ paint: IslePaint) { polygon(alongZ ? points.reversed() : points, paint) }
        quad([p(-1, 1, 0), p(1, 1, 0), p(1, 0, 1), p(-1, 0, 1)], paint)
        quad([p(1, -1, 0), p(-1, -1, 0), p(-1, 0, 1), p(1, 0, 1)], paint)
        quad([p(1, 1, 0), p(1, -1, 0), p(1, 0, 1)], wall ?? paint)
        quad([p(-1, -1, 0), p(-1, 1, 0), p(-1, 0, 1)], wall ?? paint)
        quad([p(-1, -1, 0), p(1, -1, 0), p(1, 1, 0), p(-1, 1, 0)], paint)
    }

    /// 飛簷屋頂：下段平緩外挑、上段收陡，四角自然上翹的東方屋頂。
    public func eaves(
        _ w: Float, _ h: Float, _ d: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, topW: Float = 0.12, topD: Float = 0.12
    ) {
        box(w, 0.022, d, x, y, z, paint.shade(-0.22), bevel: 0.004)
        hip(w * 0.99, h * 0.34, d * 0.99, x, y + 0.02, z, paint, topW: 0.66, topD: 0.66)
        hip(w * 0.655, h * 0.66, d * 0.655, x, y + 0.02 + h * 0.34, z, paint.shade(0.06), topW: topW / 0.66, topD: topD / 0.66)
    }

    /// 圓環，預設直立面向 +z；`flat` 則水平放置。
    public func ring(
        _ radius: Float, _ pipe: Float,
        _ x: Float, _ y: Float, _ z: Float,
        _ paint: IslePaint, flat: Bool = false, seg: Int = 28
    ) {
        let sides = 6
        let center = V3(x, y, z)
        func vertex(_ i: Int, _ j: Int) -> (V3, V3) {
            let a = Float(i) / Float(seg) * 2 * .pi, b = Float(j) / Float(sides) * 2 * .pi
            let n = V3(cos(a) * cos(b), sin(a) * cos(b), sin(b))
            let p = V3(cos(a) * radius, sin(a) * radius, 0) + n * pipe
            return flat ? (center + V3(p.x, p.z, -p.y), V3(n.x, n.z, -n.y)) : (center + p, n)
        }
        for i in 0..<seg {
            for j in 0..<sides {
                let (p00, n00) = vertex(i, j), (p10, n10) = vertex(i + 1, j)
                let (p01, n01) = vertex(i, j + 1), (p11, n11) = vertex(i + 1, j + 1)
                emit(IsleTriangle(a: p00, b: p10, c: p11, na: n00, nb: n10, nc: n11, paint: paint))
                emit(IsleTriangle(a: p00, b: p11, c: p01, na: n00, nb: n11, nc: n01, paint: paint))
            }
        }
    }

    /// 兩點之間的圓桿（繩索、支架、欄杆）。
    public func rod(_ from: V3, _ to: V3, _ r: Float, _ paint: IslePaint, seg: Int = 6) {
        let delta = to - from
        let length = isleDot(delta, delta).squareRoot()
        guard length > 0.0001 else { return }
        let dir = delta / length
        let side = isleUnit(isleCross(dir, abs(dir.y) > 0.9 ? V3(1, 0, 0) : V3(0, 1, 0)))
        let up = isleCross(side, dir)
        for i in 0..<seg {
            let a = Float(i) / Float(seg) * 2 * .pi, b = Float(i + 1) / Float(seg) * 2 * .pi
            let n0 = side * cos(a) + up * sin(a), n1 = side * cos(b) + up * sin(b)
            let p0 = from + n0 * r, p1 = from + n1 * r, q0 = to + n0 * r, q1 = to + n1 * r
            // side × up = -dir，逆時針要反向繞
            emit(IsleTriangle(a: p0, b: q0, c: q1, na: n0, nb: n0, nc: n1, paint: paint))
            emit(IsleTriangle(a: p0, b: q1, c: p1, na: n0, nb: n1, nc: n1, paint: paint))
        }
        polygon((0..<seg).reversed().map { i in
            let a = Float(i) / Float(seg) * 2 * .pi
            return to + (side * cos(a) + up * sin(a)) * r
        }, paint)
    }
}
