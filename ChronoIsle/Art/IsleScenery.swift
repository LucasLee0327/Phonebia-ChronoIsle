import Foundation

/// 植栽與周邊小景。3D 浮空島與 2.5D 海島用同一套。
public enum IsleScenery {
    /// 固定的偽隨機，讓岩石凹凸與植栽位置每次開 App 都一樣。
    static func noise(_ a: Int, _ b: Int) -> Float {
        var x = UInt32(truncatingIfNeeded: a &* 374_761_393 &+ b &* 668_265_263 &+ 1_274_126_177)
        x = (x ^ (x >> 13)) &* 1_274_126_177
        return Float((x ^ (x >> 16)) & 0xFFFF) / 65535
    }

    /// 圓角方形輪廓（超橢圓）；`half` 是邊到中心的距離。
    static func outline(_ angle: Float, half: Float, power: Float) -> V3 {
        let c = cos(angle), s = sin(angle)
        let r = pow(pow(abs(c), power) + pow(abs(s), power), -1 / power)
        return V3(c * r * half, 0, s * r * half)
    }

    struct Level {
        var half: Float
        var y: Float
        var rough: Float
        /// 從上一層連到這一層的側面顏色。
        var paint: IslePaint
        init(_ half: Float, _ y: Float, _ rough: Float, _ paint: IslePaint) {
            self.half = half
            self.y = y
            self.rough = rough
            self.paint = paint
        }
    }

    /// 由上往下放樣；第一層會封頂。
    static func loft(_ s: IsleSculptor, _ levels: [Level], power: Float, segments: Int = 44, seed: Int = 0) {
        func ring(_ k: Int) -> [V3] {
            (0..<segments).map { i in
                let level = levels[k]
                let wobble = 1 + level.rough * (noise(i, seed + k * 17) * 2 - 1)
                let p = outline(Float(i) / Float(segments) * 2 * .pi, half: level.half * wobble, power: power)
                return V3(p.x, level.y + level.rough * 0.7 * (noise(i + 91, seed + k) - 0.5), p.z)
            }
        }
        var upper = ring(0)
        s.polygon(upper.reversed(), levels[0].paint)
        for k in 1..<levels.count {
            let lower = ring(k)
            for i in 0..<segments {
                let j = (i + 1) % segments
                let paint = levels[k].paint.shade((noise(i, seed + k * 31) - 0.5) * 0.16)
                s.polygon([lower[j], lower[i], upper[i]], paint)
                s.polygon([lower[j], upper[i], upper[j]], paint)
            }
            upper = lower
        }
    }

    // MARK: - Props

    static func rock(_ s: IsleSculptor, _ r: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint = IslePaint(0.62, 0.65, 0.70)) {
        s.ball(r, x, y + r * 0.35, z, paint, sy: 0.72, seg: 6)
        s.ball(r * 0.6, x + r * 0.8, y + r * 0.2, z + r * 0.35, paint.shade(-0.12), sy: 0.75, seg: 6)
    }

    static func flowers(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint) {
        for i in 0..<5 {
            let dx = (noise(i, Int(x * 40) + 7) - 0.5) * 0.26, dz = (noise(i + 9, Int(z * 40) + 3) - 0.5) * 0.18
            s.cyl(0.006, 0.05, x + dx, y, z + dz, IslePaint(0.30, 0.56, 0.32), seg: 4)
            s.ball(0.022, x + dx, y + 0.06, z + dz, i % 3 == 0 ? paint.shade(0.4) : paint, seg: 6)
        }
    }

    static func roundTree(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ crown: IslePaint) {
        s.cone(0.045 * k, 0.03 * k, 0.26 * k, x, y, z, IslePaint(0.50, 0.35, 0.23), seg: 7)
        s.ball(0.17 * k, x, y + 0.38 * k, z, crown, sy: 0.92, seg: 10)
        s.ball(0.11 * k, x + 0.11 * k, y + 0.32 * k, z + 0.07 * k, crown.shade(-0.10), seg: 9)
        s.ball(0.10 * k, x - 0.05 * k, y + 0.50 * k, z + 0.04 * k, crown.shade(0.18), seg: 9)
    }

    static func pine(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let leaf = IslePaint(0.22, 0.48, 0.36)
        s.cyl(0.026 * k, 0.12 * k, x, y, z, IslePaint(0.44, 0.31, 0.22), seg: 6)
        for j in 0..<3 {
            let f = Float(j)
            s.cone((0.16 - f * 0.038) * k, 0.01, 0.20 * k, x, y + (0.10 + f * 0.125) * k, z, leaf.shade(f * 0.12), seg: 9)
        }
    }

    static func lantern(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ time: ResolvedTimeOfDay) {
        s.cyl(0.013, 0.26, x, y, z, IslePaint(0.24, 0.29, 0.36, finish: .metal), seg: 6)
        s.ball(0.034, x, y + 0.285, z, IslePaint(1.0, 0.86, 0.52, glow: max(0.25, Float(time.windowGlowStrength))), seg: 8)
        s.cone(0.044, 0.004, 0.024, x, y + 0.31, z, IslePaint(0.24, 0.29, 0.36, finish: .metal), seg: 8)
    }

    static func palm(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float, lean: V3) {
        let trunk = IslePaint(0.62, 0.46, 0.30), leaf = IslePaint(0.33, 0.64, 0.38)
        var points: [V3] = []
        for i in 0...4 {
            let t = Float(i) / 4
            points.append(V3(x, y, z) + V3(lean.x * t * t, 0.78 * t, lean.z * t * t) * k)
        }
        for i in 0..<4 { s.rod(points[i], points[i + 1], (0.036 - Float(i) * 0.004) * k, i % 2 == 0 ? trunk : trunk.shade(-0.1), seg: 7) }
        let top = points[4]
        for i in 0..<8 {
            let a = Float(i) / 8 * 2 * .pi + 0.2
            let dir = V3(cos(a), 0, sin(a)), side = V3(-sin(a), 0, cos(a)) * (0.05 * k)
            let mid = top + dir * (0.20 * k) + V3(0, 0.07 * k, 0), tip = top + dir * (0.40 * k) - V3(0, 0.10 * k, 0)
            let paint = leaf.shade(Float(i % 3) * 0.10 - 0.06)
            for quad in [[top, mid - side, tip, mid + side], [top, mid + side, tip, mid - side]] { s.polygon(quad, paint) }
        }
        for i in 0..<3 {
            let a = Float(i) * 2.1
            s.ball(0.030 * k, top.x + cos(a) * 0.045 * k, top.y - 0.03 * k, top.z + sin(a) * 0.045 * k, IslePaint(0.45, 0.30, 0.18), seg: 7)
        }
    }

    static func crystal(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ r: Float, _ h: Float, tilt: Float, yaw: Float) {
        let ice = IslePaint(0.35, 0.82, 1.0, glow: 0.65)
        s.at(x, y, z, yaw: yaw, pitch: .pi + tilt) {
            s.cone(r, r * 0.85, h * 0.45, 0, 0, 0, ice.shade(-0.12), seg: 6)
            s.cone(r * 0.85, 0.004, h * 0.55, 0, h * 0.45, 0, ice, seg: 6)
        }
    }

    // MARK: - 天空與海面

    /// 旁邊漂浮的小島：0 = 小樹、1 = 小屋、2 = 水晶。
    public static func islet(_ kind: Int, time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor()
        let grass = IslePaint(0.50, 0.78, 0.48), stone = IslePaint(0.45, 0.50, 0.60)
        loft(s, [
            Level(0.34, 0, 0.03, grass),
            Level(0.36, -0.06, 0.05, grass.shade(-0.15)),
            Level(0.31, -0.13, 0.08, IslePaint(0.56, 0.38, 0.27)),
            Level(0.21, -0.30, 0.15, stone),
            Level(0.09, -0.48, 0.20, stone.shade(-0.18)),
            Level(0.01, -0.60, 0.10, stone.shade(-0.28)),
        ], power: 2.6, segments: 13, seed: 40 + kind)
        switch kind {
        case 0:
            roundTree(s, -0.05, 0, -0.03, 0.95, IslePaint(0.98, 0.70, 0.80))
            flowers(s, 0.12, 0, 0.14, IslePaint(0.99, 0.90, 0.55))
        case 1:
            let glow = Float(time.windowGlowStrength)
            s.box(0.22, 0.13, 0.18, -0.02, 0, -0.03, IslePaint(0.97, 0.94, 0.88))
            s.gable(0.28, 0.12, 0.24, -0.02, 0.13, -0.03, IslePaint(0.86, 0.42, 0.36), wall: IslePaint(0.97, 0.94, 0.88))
            s.box(0.05, 0.05, 0.01, 0.04, 0.05, 0.062, IslePaint(1, 0.84, 0.48, glow: time.isLit ? 0.5 + glow * 0.5 : 0.1), bevel: 0)
            s.box(0.05, 0.085, 0.01, -0.07, 0, 0.062, IslePaint(0.48, 0.32, 0.21), bevel: 0)
            pine(s, 0.20, 0, -0.10, 0.55)
        default:
            rock(s, 0.10, -0.08, 0, -0.04)
            for (x, z, h) in [(Float(0.06), Float(0.0), Float(0.26)), (0.14, 0.10, 0.16), (0.02, 0.13, 0.12)] {
                s.cone(0.045, 0.036, h * 0.6, x, 0, z, IslePaint(0.62, 0.52, 0.98, glow: 0.5), seg: 6)
                s.cone(0.036, 0.002, h * 0.4, x, h * 0.6, z, IslePaint(0.76, 0.68, 1.0, glow: 0.6), seg: 6)
            }
        }
        return s.model
    }

    public static func cloud(seed: Int) -> IsleModel {
        let s = IsleSculptor()
        let puff = IslePaint(0.98, 0.99, 1.0, glow: 0.14)
        for i in 0..<6 {
            let x = (Float(i) - 2.5) * 0.24
            let r = 0.17 + 0.13 * (1 - abs(x) / 0.75) + 0.05 * noise(i, seed)
            s.ball(r, x, r * 0.35, (noise(i, seed + 4) - 0.5) * 0.22, puff, sy: 0.68, seg: 10)
        }
        return s.model
    }

    /// 2.5D 海面上的小帆船。
    public static func sailboat(sail: String) -> IsleModel {
        let s = IsleSculptor()
        s.hip(0.13, 0.09, 0.42, 0, 0, 0, IslePaint(0.98, 0.96, 0.92), topW: 1.5, topD: 1.25)
        s.box(0.17, 0.016, 0.50, 0, 0.088, 0, IslePaint(0.62, 0.42, 0.27), bevel: 0.004)
        s.cyl(0.010, 0.62, 0, 0.09, 0.02, IslePaint(0.40, 0.28, 0.19), seg: 6)
        let cloth = IslePaint(hex: sail)
        for (points, paint) in [
            ([V3(0, 0.70, 0.0), V3(0, 0.17, 0.0), V3(0.05, 0.17, -0.26)], cloth),
            ([V3(0, 0.62, 0.04), V3(0.03, 0.17, 0.26), V3(0, 0.17, 0.05)], IslePaint(0.99, 0.98, 0.95)),
        ] {
            s.polygon(points, paint)
            s.polygon(points.reversed(), paint)
        }
        return s.model
    }
}
