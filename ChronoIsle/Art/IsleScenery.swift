import Foundation

/// 島嶼地形與周邊小景。3D 浮空島與 2.5D 海島各有一座，但使用同一套雕刻工具與植栽。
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

    private static func crystal(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ r: Float, _ h: Float, tilt: Float, yaw: Float) {
        let ice = IslePaint(0.35, 0.82, 1.0, glow: 0.65)
        s.at(x, y, z, yaw: yaw, pitch: .pi + tilt) {
            s.cone(r, r * 0.85, h * 0.45, 0, 0, 0, ice.shade(-0.12), seg: 6)
            s.cone(r * 0.85, 0.004, h * 0.55, 0, h * 0.45, 0, ice, seg: 6)
        }
    }

    // MARK: - 3D 浮空島

    /// 地塊以外的島體：草緣、土層、岩底、水晶、圍籬與植栽。地塊頂面 y = 0。
    public static func skyIsland(time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor()
        let grass = IslePaint(0.52, 0.79, 0.47), soil = IslePaint(0.58, 0.40, 0.28), stone = IslePaint(0.47, 0.52, 0.62)
        loft(s, [
            Level(2.99, -0.035, 0, grass),
            Level(3.04, -0.13, 0.010, grass.shade(-0.14)),
            Level(2.95, -0.21, 0.014, soil.shade(0.12)),
            Level(2.90, -0.48, 0.022, soil),
            Level(2.66, -0.78, 0.045, soil.shade(-0.26)),
            Level(2.28, -1.22, 0.090, stone),
            Level(1.52, -1.86, 0.150, stone.shade(-0.14)),
            Level(0.78, -2.44, 0.200, stone.shade(-0.26)),
            Level(0.10, -2.92, 0.100, stone.shade(-0.36)),
        ], power: 6, seed: 5)
        crystal(s, 0.05, -2.62, 0.05, 0.20, 0.86, tilt: 0.05, yaw: 0)
        crystal(s, 0.42, -2.18, 0.30, 0.13, 0.62, tilt: -0.35, yaw: 0.7)
        crystal(s, -0.46, -2.12, 0.34, 0.12, 0.55, tilt: -0.35, yaw: -0.8)
        crystal(s, 0.66, -1.90, -0.30, 0.10, 0.46, tilt: -0.40, yaw: 1.9)
        // 垂掛的藤蔓
        for i in 0..<14 where i % 5 != 0 {
            let p = outline(Float(i) / 14 * 2 * .pi, half: 3.03, power: 6)
            let length = 0.22 + 0.42 * noise(i, 3)
            for j in 0..<4 {
                s.ball(0.055 - Float(j) * 0.008, p.x, -0.12 - length * Float(j) / 4, p.z, IslePaint(0.36, 0.64, 0.40).shade(Float(j) * -0.08), sy: 1.3, seg: 6)
            }
        }
        // 後側木圍籬
        let wood = IslePaint(0.80, 0.66, 0.48)
        for (yaw, skip) in [(Float(0), -1), (Float.pi / 2, 3)] {
            s.at(0, -0.035, 0, yaw: yaw) {
                // 第 7 根柱子的位置留給橋頭
                for i in 0..<11 where i != 7 {
                    let x = -2.25 + Float(i) * 0.45
                    s.box(0.045, 0.19, 0.045, x, 0, -2.80, wood, bevel: 0.008)
                    if i < 10, i != skip, i != 6 {
                        s.box(0.45, 0.026, 0.018, x + 0.225, 0.06, -2.80, wood.shade(-0.08), bevel: 0.004)
                        s.box(0.45, 0.026, 0.018, x + 0.225, 0.125, -2.80, wood.shade(-0.08), bevel: 0.004)
                    }
                }
            }
        }
        let y: Float = -0.04
        let green = IslePaint(0.42, 0.70, 0.40), blossom = IslePaint(0.98, 0.70, 0.80)
        roundTree(s, -2.62, y, -2.58, 1.25, green)
        pine(s, -2.70, y, -2.05, 1.05)
        pine(s, -2.05, y, -2.72, 0.9)
        roundTree(s, 2.60, y, -2.58, 1.1, blossom)
        pine(s, 2.74, y, -1.95, 0.85)
        roundTree(s, -2.62, y, 2.55, 0.95, blossom)
        pine(s, -2.74, y, 1.75, 0.8)
        roundTree(s, 2.62, y, 2.60, 0.62, green.shade(0.1))
        for (x, z, r) in [(Float(2.74), Float(1.55), Float(0.11)), (-1.6, 2.78, 0.10), (1.62, 2.80, 0.08), (-2.78, 0.2, 0.09), (2.74, -2.28, 0.09), (0.2, -2.78, 0.09)] {
            rock(s, r, x, y, z)
        }
        for (x, z, c) in [(Float(-0.6), Float(2.76), "#F9A8D4"), (2.10, 2.76, "#FDE68A"), (2.76, 0.85, "#C4B5FD"), (-2.76, 1.05, "#FDBA74"), (2.76, -1.55, "#F9A8D4"), (-2.76, -1.55, "#FDE68A")] {
            flowers(s, x, y, z, IslePaint(hex: c))
        }
        for (x, z) in [(Float(0.65), Float(2.78)), (-2.15, 2.78), (2.78, 2.10), (2.78, -0.55)] { lantern(s, x, y, z, time) }
        // 泉眼：瀑布的源頭
        s.cyl(0.20, 0.02, 2.80, -0.045, 0.15, IslePaint(0.66, 0.69, 0.74), seg: 14)
        s.cyl(0.165, 0.012, 2.80, -0.028, 0.15, IslePaint(0.45, 0.82, 0.96, glow: 0.2, finish: .gloss), seg: 14)
        for (dx, dz) in [(Float(-0.12), Float(0.19)), (-0.19, 0.02), (-0.13, -0.17)] { rock(s, 0.055, 2.80 + dx, -0.04, 0.15 + dz) }
        return s.model
    }

    /// 從島緣落下的水幕；半透明，獨立成一個節點。
    public static func waterfall() -> IsleModel {
        let s = IsleSculptor()
        let curve: [V3] = [V3(2.86, -0.02, 0), V3(3.02, -0.05, 0), V3(3.10, -0.20, 0), V3(3.14, -0.80, 0), V3(3.17, -1.60, 0), V3(3.19, -2.55, 0)]
        func sheet(_ z: Float, _ width: Float, _ out: Float, _ paint: IslePaint) {
            for i in 0..<(curve.count - 1) {
                let p = curve[i] + V3(out, 0, 0), q = curve[i + 1] + V3(out, 0, 0)
                let a = V3(0, 0, z - width / 2), b = V3(0, 0, z + width / 2)
                s.polygon([p + b, q + b, q + a, p + a], paint)
                s.polygon([p + a, q + a, q + b, p + b], paint)
            }
        }
        sheet(0.15, 0.34, 0, IslePaint(0.46, 0.80, 0.98, alpha: 0.62, glow: 0.25))
        for (z, w) in [(Float(0.05), Float(0.045)), (0.15, 0.07), (0.26, 0.04)] {
            sheet(z, w, 0.012, IslePaint(0.92, 0.98, 1.0, alpha: 0.70, glow: 0.4))
        }
        return s.model
    }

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

    // MARK: - 2.5D 海島

    /// 2.5D 海島底圖：草地棋盤、斷崖、沙灘、淺灘、椰子樹、碼頭。
    /// 高的東西只放在後方與兩側，前緣只放矮物，才不會和建築前後顛倒。
    public static func seaIsland(time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor()
        let sea: Float = -0.42
        for (half, alpha) in [(Float(3.95), Float(0.16)), (3.70, 0.22), (3.48, 0.30)] {
            let ring = (0..<48).map { outline(Float($0) / 48 * 2 * .pi, half: half * (1 + 0.012 * (noise($0, 8) - 0.5)), power: 4.4) + V3(0, sea + (3.95 - half) * 0.02, 0) }
            s.polygon(ring.reversed(), IslePaint(0.42, 0.90, 0.90, alpha: alpha, glow: 0.12))
        }
        let sand = IslePaint(0.97, 0.88, 0.67)
        loft(s, [Level(2.80, -0.25, 0, sand), Level(3.18, -0.36, 0.012, sand), Level(3.32, -0.45, 0.016, sand.shade(-0.14))], power: 4.6, segments: 48, seed: 2)
        let grass = IslePaint(0.40, 0.68, 0.40)
        loft(s, [
            Level(2.74, -0.012, 0, grass),
            Level(2.79, -0.07, 0.006, grass.shade(-0.10)),
            Level(2.74, -0.10, 0.008, IslePaint(0.66, 0.47, 0.33)),
            Level(2.79, -0.31, 0.014, IslePaint(0.55, 0.38, 0.27)),
        ], power: 9, segments: 56, seed: 9)
        for gx in 0..<5 {
            for gz in 0..<5 {
                let paint = (gx + gz) % 2 == 0 ? IslePaint(0.52, 0.80, 0.50) : IslePaint(0.46, 0.74, 0.46)
                let x = Float(gx) - 2, z = Float(gz) - 2
                s.box(0.965, 0.05, 0.965, x, -0.05, z, paint, bevel: 0.014)
                // 草叢點綴，避免空地看起來像塑膠板
                for k in 0..<3 {
                    let dx = (noise(gx * 5 + gz, k) - 0.5) * 0.7, dz = (noise(gz * 7 + gx, k + 20) - 0.5) * 0.7
                    s.cone(0.012, 0.001, 0.05, x + dx, 0, z + dz, paint.shade(-0.14), seg: 4)
                    s.cone(0.010, 0.001, 0.036, x + dx + 0.025, 0, z + dz + 0.01, paint.shade(-0.08), seg: 4)
                }
            }
        }
        palm(s, -2.62, -0.28, 2.98, 1.0, lean: V3(-0.20, 0, 0.12))
        palm(s, -3.02, -0.30, 2.30, 0.8, lean: V3(-0.22, 0, -0.05))
        palm(s, 2.98, -0.28, -2.62, 1.05, lean: V3(0.20, 0, -0.12))
        palm(s, -2.86, -0.28, -2.80, 0.95, lean: V3(-0.10, 0, -0.18))
        palm(s, -2.20, -0.28, -3.02, 0.75, lean: V3(0.16, 0, -0.14))
        pine(s, -2.98, -0.28, -0.1, 0.8)
        for (x, z, r) in [(Float(3.12), Float(-1.75), Float(0.13)), (3.02, 2.62, 0.12), (2.62, 3.06, 0.09), (-3.08, 0.9, 0.11), (0.1, -3.08, 0.12), (3.42, -2.0, 0.09), (-3.4, -2.2, 0.12)] {
            rock(s, r, x, -0.36, z)
        }
        // 碼頭（往左前方伸出）
        let plank = IslePaint(0.74, 0.56, 0.38)
        for i in 0..<9 { s.box(0.42, 0.028, 0.125, -0.9, -0.24, 2.96 + Float(i) * 0.14, plank.shade(i % 2 == 0 ? 0.06 : -0.06), bevel: 0.004) }
        for z in [Float(3.35), 3.75, 4.10] {
            for x in [Float(-1.12), -0.68] { s.cyl(0.026, 0.30, x, -0.44, z, plank.shade(-0.3), seg: 7) }
        }
        lantern(s, -0.68, -0.21, 4.06, time)
        // 小艇
        s.at(-0.32, -0.42, 3.82, yaw: 0.15) {
            s.hip(0.20, 0.10, 0.52, 0, 0, 0, IslePaint(0.86, 0.36, 0.32), topW: 1.25, topD: 1.12)
            s.box(0.20, 0.012, 0.50, 0, 0.094, 0, IslePaint(0.50, 0.34, 0.22), bevel: 0)
            for z in [Float(-0.10), 0.10] { s.box(0.21, 0.016, 0.05, 0, 0.106, z, plank, bevel: 0.002) }
        }
        // 右側沙灘：陽傘、浴巾、海星
        s.cyl(0.011, 0.36, 3.10, -0.33, 1.15, IslePaint(0.97, 0.96, 0.93), seg: 6)
        for g in 0..<8 {
            let a0 = Float(g) / 8 * 2 * .pi, a1 = Float(g + 1) / 8 * 2 * .pi
            let paint = g % 2 == 0 ? IslePaint(0.95, 0.42, 0.44) : IslePaint(0.99, 0.96, 0.90)
            let c = V3(3.10, 0.08, 1.15)
            s.polygon([c + V3(cos(a1) * 0.22, -0.08, sin(a1) * 0.22), c + V3(cos(a0) * 0.22, -0.08, sin(a0) * 0.22), c], paint)
        }
        s.box(0.16, 0.012, 0.34, 3.08, -0.325, 1.62, IslePaint(0.36, 0.72, 0.88), bevel: 0.002)
        s.box(0.165, 0.013, 0.05, 3.08, -0.325, 1.62, IslePaint(0.98, 0.95, 0.88), bevel: 0)
        for (x, z, c) in [(Float(1.6), Float(3.06), "#FB923C"), (0.4, 3.14, "#F9A8D4"), (3.14, 0.35, "#FDE68A")] {
            for i in 0..<5 {
                let a = Float(i) / 5 * 2 * .pi
                s.ball(0.024, x + cos(a) * 0.03, -0.345, z + sin(a) * 0.03, IslePaint(hex: c), sy: 0.4, seg: 6)
            }
        }
        return s.model
    }

    /// 連接兩座島的木拱橋。原點在橋面中央下方、與草地同高；`alongX` 決定方向。
    public static func bridge(pitch: Float, alongX: Bool, footing: Float, time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor()
        let wood = IslePaint(0.78, 0.58, 0.39), rope = IslePaint(0.95, 0.90, 0.78)
        // 兩端各踏進草地一點點
        let half = pitch / 2 - 2.58
        let steps = max(6, Int((half * 2 / 0.13).rounded()))
        func arch(_ t: Float) -> Float { 0.02 + 0.20 * (1 - t * t) }
        s.at(0, 0, 0, yaw: alongX ? .pi / 2 : 0) {
            for i in 0..<steps {
                let t = (Float(i) + 0.5) / Float(steps) * 2 - 1
                s.box(0.48, 0.03, half * 2 / Float(steps) * 0.86, 0, arch(t), t * half, wood.shade(i % 2 == 0 ? 0.08 : -0.05), bevel: 0.004)
            }
            for side in [Float(-0.24), 0.24] {
                var last: V3?
                for i in 0...6 {
                    let t = Float(i) / 3 - 1, z = t * half * 0.97
                    s.cyl(0.018, 0.17, side, arch(t), z, wood.shade(-0.22), seg: 6)
                    let top = V3(side, arch(t) + 0.15, z)
                    if let last { s.rod(last, top, 0.010, rope, seg: 5) }
                    last = top
                }
                // 橋墩只立在中段，兩端直接搭在草地上
                if footing < 0 {
                    for t in [Float(-0.42), 0.42] {
                        s.cyl(0.030, arch(t) - footing, side * 0.8, footing, t * half, wood.shade(-0.32), seg: 7)
                    }
                }
            }
            lantern(s, 0.24, arch(0) + 0.02, 0, time)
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
