import Foundation

/// 極光雪國：雪屋、木屋與很安靜的天空。
extension IsleSeriesArt {
    static let aurora: [IsleSeriesArt] = [
        IsleSeriesArt(.aurora, "little_igloo", "小雪屋", .ed1Common, .single, "#EAF4FF", "#93C5FD", "#FDBA74", "外面零下二十度，裡面剛好放得下兩杯茶", igloo),
        IsleSeriesArt(.aurora, "snowman_trio", "雪人一家", .ed1Common, .single, "#F8FBFF", "#E5484D", "#F59E0B", "春天來之前，他們哪裡也不去", snowmen),
        IsleSeriesArt(.aurora, "ice_fishing", "冰釣小棚", .ed1Common, .single, "#D9533F", "#BFE3F7", "#F8FBFF", "等一條魚，等一個下午", iceFishing),
        IsleSeriesArt(.aurora, "cocoa_hut", "熱可可小屋", .ed1Common, .single, "#8C5A3C", "#F8FBFF", "#E5484D", "棉花糖要放兩顆，這是規矩", cocoaHut),
        IsleSeriesArt(.aurora, "sled_dogs", "雪橇犬隊", .ed1Common, .duo, "#E5484D", "#F8FBFF", "#64748B", "牠們只知道一個方向：前面", sledDogs),
        IsleSeriesArt(.aurora, "frozen_rink", "星光溜冰場", .ed2Craft, .square, "#BFE3F7", "#F8FBFF", "#FDE68A", "跌倒了就坐一下，冰面上有星星", frozenRink),
        IsleSeriesArt(.aurora, "ski_lift", "雪嶺纜車", .ed2Craft, .trio, "#E5484D", "#F8FBFF", "#FACC15", "慢慢上去，快快下來", skiLift),
        IsleSeriesArt(.aurora, "pine_lodge", "松林木屋", .ed2Craft, .single, "#A86B3C", "#F8FBFF", "#34D399", "壁爐的柴剛剛好，書也剛剛好", pineLodge),
        IsleSeriesArt(.aurora, "aurora_dome", "極光玻璃屋", .ed3Landmark, .duo, "#F1F5F9", "#34D399", "#A78BFA", "躺著就好，天空會自己演完", auroraDome),
        IsleSeriesArt(.aurora, "ice_palace", "冰晶宮殿", .ed3Landmark, .corner, "#C7E6FB", "#7DB8F0", "#F8FBFF", "整座宮殿都是冬天寫的字", icePalace),
    ]

    private static func snowyPine(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        s.cyl(0.020 * k, 0.07 * k, x, y, z, c.wood, seg: 6)
        for i in 0..<3 {
            let r: Float = (0.125 - Float(i) * 0.030) * k, h: Float = y + (0.06 + Float(i) * 0.095) * k
            s.cone(r, 0.012 * k, 0.15 * k, x, h, z, IslePaint(0.24, 0.48, 0.42).shade(Float(i) * 0.06), seg: 9)
            s.cone(r * 0.72, 0.010 * k, 0.108 * k, x, h + 0.050 * k, z, c.snow, seg: 9)
        }
    }

    /// 屋頂積雪：蓋在 gable 上面的一層厚雪。
    private static func snowRoof(_ s: IsleSculptor, _ b: IsleBlock, _ rise: Float, _ c: IslePalette, wall: IslePaint, over: Float = 0.06, alongZ: Bool = false) {
        s.gableRoof(b, rise, c.darkWood, wall: wall, over: over, alongZ: alongZ)
        let w = alongZ ? b.w : b.d, len = (alongZ ? b.d : b.w) / 2 + over - 0.012, half = w / 2 + over * 0.72, t: Float = 0.026
        s.at(b.x, b.top, b.z, yaw: alongZ ? .pi / 2 : 0) {
            let drop = -rise * (over * 0.72) / (w / 2)
            s.prism([(0, rise + t), (half, drop + t), (half + 0.012, drop + t + 0.020), (half * 0.96, drop + t + 0.055), (0, rise + t + 0.060)], from: -len, to: len, c.snow)
            s.prism([(0, rise + t), (-half, drop + t), (-half - 0.012, drop + t + 0.020), (-half * 0.96, drop + t + 0.055), (0, rise + t + 0.060)], from: -len, to: len, c.snow.shade(-0.04))
        }
    }

    private static func igloo(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.snow)
        let y: Float = 0.034, r: Float = 0.29, x: Float = -0.04, z: Float = -0.10
        for row in 0..<6 {
            let a0 = Float(row) / 6 * .pi / 2 * 0.96, a1 = Float(row + 1) / 6 * .pi / 2 * 0.96
            let p: [(r: Float, y: Float)] = [(cos(a0) * r, sin(a0) * r), (cos((a0 + a1) / 2) * r * 1.014, sin((a0 + a1) / 2) * r * 1.014), (cos(a1) * r, sin(a1) * r)]
            let n = [18, 18, 16, 14, 10, 6][row]
            s.lathe(p, x, y, z, c.main, seg: n * 2, bands: (0..<(n * 2)).map { c.main.shade((IsleScenery.noise($0 / 2, row) - 0.5) * 0.16) })
        }
        s.ball(0.05, x, y + r - 0.016, z, c.main, sy: 0.4, seg: 10)
        // 入口隧道
        for k in 0..<3 { s.at(x, y, z + 0.28 + Float(k) * 0.055) { s.archway(0.17, 0.035, 0.050, 0.054, k % 2 == 0 ? c.main : c.main.shade(-0.06), seg: 9) } }
        s.at(x, y, z + 0.27) { s.box(0.17, 0.035, 0.02, 0, 0, 0, c.lit(c.accent, day: 0.3), bevel: 0); s.disc(0.085, 0.02, 0, 0.035, -0.01, c.lit(c.accent, day: 0.3), seg: 16) }
        s.box(0.16, 0.006, 0.12, x, 0.034, 0.37, c.second, bevel: 0)
        // 插在雪裡的滑雪板、木柴、燈籠
        for (k, dx) in [Float(0.30), Float(0.37)].enumerated() { s.at(dx, 0.03, -0.14, roll: k == 0 ? 0.08 : -0.06) { s.box(0.032, 0.42, 0.012, 0, 0, 0, k == 0 ? c.vermilion : IslePaint(0.30, 0.52, 0.86), bevel: 0.004) } }
        for i in 0..<5 { let upper = i > 2, lz: Float = 0.22 + Float(upper ? i - 3 : i) * 0.042 + (upper ? 0.02 : 0); s.at(0.31, upper ? 0.091 : 0.055, lz, yaw: .pi / 2) { s.disc(0.021, 0.15, 0, 0, -0.075, c.wood, seg: 8) } }
        s.cyl(0.006, 0.16, -0.30, 0.034, 0.30, c.iron, seg: 5)
        s.box(0.045, 0.060, 0.045, -0.30, 0.18, 0.30, c.bulb, bevel: 0.006)
        s.hip(0.060, 0.025, 0.060, -0.30, 0.24, 0.30, c.iron, topW: 0.1, topD: 0.1)
        snowyPine(s, c, 0.34, 0.034, -0.36, 0.95)
        s.ball(0.09, -0.38, 0.03, -0.34, c.snow, sy: 0.5, seg: 10)
    }

    private static func snowmen(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.snow.shade(-0.05))
        func man(_ x: Float, _ z: Float, _ k: Float, _ yaw: Float, _ scarf: IslePaint, hat: Int) {
            s.at(x, 0.034, z, yaw: yaw) {
                s.ball(0.135 * k, 0, 0.110 * k, 0, c.snow, sy: 0.92, seg: 16)
                s.ball(0.100 * k, 0, 0.285 * k, 0, c.snow, seg: 15)
                s.ball(0.075 * k, 0, 0.420 * k, 0, c.snow, seg: 14)
                s.ring(0.066 * k, 0.019 * k, 0, 0.360 * k, 0, scarf, flat: true, seg: 16)
                s.box(0.036 * k, 0.11 * k, 0.014 * k, 0.045 * k, 0.255 * k, 0.088 * k, scarf, bevel: 0.002)
                for e in [Float(-1), 1] { s.ball(0.010 * k, e * 0.026 * k, 0.437 * k, 0.068 * k, c.ink, seg: 6) }
                s.at(0, 0.415 * k, 0.070 * k, pitch: .pi / 2) { s.cone(0.014 * k, 0.001, 0.07 * k, 0, 0, 0, c.accent, seg: 7) }
                for b in 0..<3 { s.ball(0.010 * k, 0, (0.235 + Float(b) * 0.042) * k, (0.094 + (b == 1 ? 0.006 : 0)) * k, c.ink, seg: 6) }
                for e in [Float(-1), 1] { let a = V3(e * 0.085 * k, 0.30 * k, 0), b = V3(e * 0.20 * k, 0.38 * k, 0.02 * k); s.rod(a, b, 0.007 * k, c.darkWood, seg: 5); s.rod(a + (b - a) * 0.7, a + (b - a) * 0.7 + V3(e * 0.01 * k, 0.05 * k, 0), 0.005 * k, c.darkWood, seg: 4) }
                switch hat {
                case 0: s.cyl(0.085 * k, 0.010 * k, 0, 0.478 * k, 0, c.ink, seg: 16); s.cyl(0.055 * k, 0.095 * k, 0, 0.485 * k, 0, c.ink, seg: 14); s.cyl(0.057 * k, 0.020 * k, 0, 0.490 * k, 0, scarf, seg: 14)
                case 1: s.cone(0.070 * k, 0.045 * k, 0.05 * k, 0, 0.455 * k, 0, scarf, seg: 14); s.cone(0.045 * k, 0.010 * k, 0.035 * k, 0, 0.505 * k, 0, scarf.shade(0.15), seg: 14); s.ball(0.022 * k, 0, 0.550 * k, 0, c.white, seg: 8)
                default: s.ring(0.078 * k, 0.010 * k, 0, 0.425 * k, 0, scarf, seg: 16); for e in [Float(-1), 1] { s.ball(0.026 * k, e * 0.078 * k, 0.420 * k, 0, scarf, sx: 0.6, seg: 8) }
                }
            }
        }
        man(-0.12, -0.12, 1.12, 0.25, c.second, hat: 0)
        man(0.20, -0.02, 0.88, -0.15, IslePaint(0.30, 0.62, 0.52), hat: 1)
        man(0.00, 0.24, 0.56, 0.3, IslePaint(0.98, 0.76, 0.34), hat: 2)
        // 雪球堆、小雪橇、腳印
        for (x, y, z) in [(Float(-0.34), Float(0.06), Float(0.28)), (-0.27, 0.06, 0.31), (-0.33, 0.06, 0.35), (-0.315, 0.108, 0.315)] { s.ball(0.034, x, y, z, c.snow, seg: 9) }
        s.at(0.31, 0.05, 0.30, yaw: 0.5) { for z in [Float(-0.05), 0.05] { s.box(0.24, 0.012, 0.012, 0, 0, z, c.vermilion, bevel: 0); s.rod(V3(0.12, 0.005, z), V3(0.15, 0.04, z), 0.006, c.vermilion) }; for i in 0..<4 { s.box(0.040, 0.010, 0.14, -0.08 + Float(i) * 0.052, 0.022, 0, c.wood.shade(0.2), bevel: 0) } ; for x in [Float(-0.07), 0.07] { for z in [Float(-0.05), 0.05] { s.box(0.010, 0.014, 0.010, x, 0.010, z, c.wood, bevel: 0) } } }
        for i in 0..<6 { s.ball(0.018, 0.42 - Float(i) * 0.05, 0.034, 0.14 + Float(i % 2) * 0.04, c.snow.shade(-0.2), sy: 0.15, seg: 6) }
        snowyPine(s, c, -0.36, 0.034, -0.34, 0.85)
        snowyPine(s, c, 0.36, 0.034, -0.36, 1.1)
    }

    private static func iceFishing(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.snow)
        s.plate([(-0.43, 0.02), (0.43, -0.10), (0.44, 0.43), (-0.43, 0.43)], 0.032, 0.008, c.second.finished(.gloss))
        for (a, b) in [(V3(-0.3, 0.042, 0.10), V3(-0.05, 0.042, 0.34)), (V3(0.10, 0.042, 0.02), V3(0.36, 0.042, 0.36)), (V3(0.18, 0.042, 0.16), V3(0.02, 0.042, 0.22))] { s.rod(a, b, 0.0035, c.white, seg: 4) }
        let b = s.block(0.40, 0.34, 0.34, -0.16, 0.055, -0.18, c.main)
        for z in [Float(-0.31), -0.05] { s.box(0.50, 0.024, 0.030, -0.16, 0.032, z, c.darkWood, bevel: 0.004) }
        for side in IsleSide.allCases { s.face(b, side) { let n = Int(b.width(side) / 0.065); for i in 1..<n { s.box(0.005, 0.335, 0.006, b.width(side) * (Float(i) / Float(n) - 0.5), 0, 0, c.main.shade(-0.18), bevel: 0) } } }
        s.face(b) { s.door(c, -0.09, 0.12, 0.23, c.white, step: false); s.window(c, 0.10, 0.14, 0.11, 0.11) }
        s.windows(b, c, cols: 1, w: 0.11, h: 0.11, base: 0.14, sides: [.right, .left, .back])
        snowRoof(s, b, 0.16, c, wall: c.main, over: 0.05)
        s.cyl(0.018, 0.16, -0.27, 0.50, -0.22, c.iron, seg: 8)
        s.cone(0.032, 0.012, 0.025, -0.27, 0.66, -0.22, c.iron, seg: 8)
        s.smoke(-0.27, 0.70, -0.22)
        // 冰洞與釣客
        s.ring(0.078, 0.018, 0.16, 0.044, 0.22, c.snow, flat: true, seg: 16)
        s.cyl(0.072, 0.003, 0.16, 0.040, 0.22, IslePaint(0.12, 0.30, 0.46, finish: .gloss), seg: 16)
        s.cyl(0.040, 0.055, 0.32, 0.038, 0.06, c.wood, seg: 9)
        s.at(0.32, 0.093, 0.06, yaw: -0.8) {
            s.cone(0.050, 0.034, 0.10, 0, 0, 0, IslePaint(0.26, 0.48, 0.76), seg: 10)
            s.ball(0.032, 0, 0.125, 0, IslePaint(0.99, 0.86, 0.74), seg: 9)
            s.cone(0.036, 0.022, 0.030, 0, 0.135, 0, c.main, seg: 10)
            s.ball(0.014, 0, 0.175, 0, c.white, seg: 6)
            for k in [Float(-0.02), 0.02] { s.rod(V3(k, 0.01, 0.02), V3(k, -0.045, 0.06), 0.013, c.ink) }
            s.rod(V3(0.03, 0.06, 0.02), V3(0, 0.07, 0.07), 0.012, IslePaint(0.26, 0.48, 0.76))
        }
        s.rod(V3(0.28, 0.16, 0.11), V3(0.17, 0.27, 0.215), 0.005, c.wood, seg: 4)
        s.rod(V3(0.17, 0.27, 0.215), V3(0.16, 0.042, 0.22), 0.002, c.white, seg: 3)
        s.cyl(0.034, 0.05, 0.35, 0.040, 0.30, c.steel, seg: 10)
        for (x, z) in [(Float(-0.24), Float(0.24)), (-0.18, 0.29)] { s.ball(0.032, x, 0.050, z, IslePaint(0.56, 0.68, 0.78, finish: .gloss), sy: 0.45, sz: 0.4, seg: 8); s.cone(0.014, 0.002, 0.02, x + 0.036, 0.042, z, IslePaint(0.56, 0.68, 0.78), seg: 4) }
        snowyPine(s, c, 0.33, 0.034, -0.32, 1.25)
    }

    private static func cocoaHut(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.snow)
        let b = s.block(0.58, 0.36, 0.38, 0, 0.035, -0.14, c.main)
        for side in IsleSide.allCases { s.face(b, side) { for i in 0..<5 { s.box(b.width(side) + 0.02, 0.060, 0.022, 0, 0.006 + Float(i) * 0.070, 0, c.main.shade(i % 2 == 0 ? 0.08 : 0.0), bevel: 0.008) } } }
        s.face(b) {
            s.box(0.42, 0.18, 0.030, 0, 0.15, 0, c.darkWood, bevel: 0)
            s.box(0.39, 0.16, 0.034, 0, 0.16, 0, c.lit(IslePaint(0.98, 0.78, 0.48), day: 0.12), bevel: 0)
            s.box(0.50, 0.020, 0.13, 0, 0.140, 0.03, c.wood.shade(0.3), bevel: 0.004)
            for i in 0..<4 { let x: Float = -0.16 + Float(i) * 0.105; s.cyl(0.024, 0.042, x, 0.160, 0.055, [c.accent, c.white, c.accent, c.white][i], seg: 10); s.cyl(0.020, 0.004, x, 0.200, 0.055, c.main.shade(-0.3), seg: 9); s.box(0.012, 0.010, 0.012, x + 0.005, 0.203, 0.055, c.white, bevel: 0.002) }
            s.awning(0, 0.345, 0.56, 0.16, c.accent, c.white, drop: 0.06)
        }
        for x in [Float(-0.16), 0.06] { s.smoke(x, 0.28, 0.12) }
        s.windows(b, c, cols: 1, w: 0.13, h: 0.13, base: 0.13, sides: [.right, .back, .left], frame: c.white)
        snowRoof(s, b, 0.18, c, wall: c.main, over: 0.06)
        // 屋頂的大馬克杯
        s.at(0.12, 0.60, -0.10) {
            s.cone(0.072, 0.082, 0.14, 0, 0, 0, c.accent, seg: 20)
            s.cyl(0.074, 0.006, 0, 0.137, 0, c.main.shade(-0.3), seg: 18)
            s.at(0.088, 0.072, 0) { s.ring(0.038, 0.012, 0, 0, 0, c.accent, seg: 14) }
            s.box(0.040, 0.034, 0.040, -0.014, 0.136, 0.010, c.white, bevel: 0.008)
            s.box(0.036, 0.030, 0.036, 0.030, 0.136, -0.022, c.white.shade(-0.04), bevel: 0.008)
            s.star(0.036, 0, 0.07, 0.080, c.white, thick: 0.008)
            s.smoke(0, 0.22, 0)
        }
        s.chimney(-0.18, 0.56, -0.20, c.brick, h: 0.12)
        s.bulbs(V3(-0.33, 0.385, 0.12), V3(0.33, 0.385, 0.12), 9, [c.bulb, c.lit(c.accent, day: 0.3), c.lit(IslePaint(0.5, 0.85, 0.6), day: 0.3)], sag: 0.02)
        for x in [Float(-0.33), 0.33] { s.box(0.018, 0.36, 0.018, x, 0.035, 0.12, c.darkWood, bevel: 0) }
        for x in [Float(-0.24), 0.22] { s.cyl(0.050, 0.07, x, 0.035, 0.32, c.wood, seg: 12); s.cyl(0.044, 0.005, x, 0.105, 0.32, c.wood.shade(0.4), seg: 12) }
        s.cyl(0.022, 0.035, -0.24, 0.110, 0.32, c.accent, seg: 9)
        snowyPine(s, c, -0.38, 0.034, -0.34, 0.9)
        snowyPine(s, c, 0.39, 0.034, -0.36, 0.7)
    }

    private static func sledDogs(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.snow)
        for z in [Float(-0.02), 0.14] { s.box(1.80, 0.003, 0.03, 0, 0.034, z, c.snow.shade(-0.14), bevel: 0) }
        // 雪橇
        s.at(-0.52, 0.035, 0.06) {
            for z in [Float(-0.11), 0.11] {
                s.box(0.52, 0.014, 0.018, 0, 0, z, c.wood, bevel: 0)
                s.rod(V3(0.25, 0.008, z), V3(0.34, 0.10, z * 0.7), 0.009, c.wood)
                for x in [Float(-0.18), 0.12] { s.rod(V3(x, 0.01, z), V3(x, 0.09, z * 0.9), 0.008, c.wood) }
                s.rod(V3(-0.22, 0.09, z * 0.9), V3(-0.28, 0.32, z * 0.8), 0.008, c.wood)
                s.rod(V3(-0.24, 0.17, z * 0.9), V3(0.33, 0.10, z * 0.7), 0.008, c.wood)
            }
            s.rod(V3(-0.28, 0.32, -0.09), V3(-0.28, 0.32, 0.09), 0.010, c.wood)
            s.box(0.50, 0.014, 0.20, 0.02, 0.085, 0, c.wood.shade(0.2), bevel: 0)
            s.box(0.22, 0.10, 0.17, 0.10, 0.099, 0, c.main, bevel: 0.02)
            s.box(0.15, 0.08, 0.16, -0.08, 0.099, 0, IslePaint(0.30, 0.50, 0.44), bevel: 0.02)
            for x in [Float(0.04), 0.16] { s.box(0.010, 0.104, 0.174, x, 0.099, 0, c.cream, bevel: 0) }
            s.ball(0.040, -0.08, 0.215, 0.02, c.cream, sx: 1.7, sy: 0.8, seg: 9)
            // 駕駛
            s.at(-0.30, 0.02, 0) { for k in [Float(-0.03), 0.03] { s.cyl(0.016, 0.10, 0, 0, k, c.ink, seg: 6) }; s.cone(0.050, 0.038, 0.13, 0, 0.09, 0, IslePaint(0.26, 0.48, 0.76), seg: 10); s.ring(0.034, 0.013, 0, 0.225, 0, c.cream, flat: true, seg: 12); s.ball(0.034, 0, 0.255, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.038, -0.006, 0.267, 0, c.main, seg: 9); for k in [Float(-1), 1] { s.rod(V3(0, 0.19, k * 0.04), V3(0.03, 0.30, k * 0.07), 0.012, IslePaint(0.26, 0.48, 0.76)) } }
        }
        // 四隻哈士奇
        func dog(_ x: Float, _ z: Float, _ step: Float) {
            s.at(x, 0.035, z) {
                s.ball(0.050, 0, 0.105, 0, c.accent, sx: 1.7, sy: 0.9, seg: 11)
                s.ball(0.042, 0.005, 0.090, 0, c.white, sx: 1.7, sy: 0.8, seg: 10)
                s.ball(0.039, 0.092, 0.160, 0, c.accent, seg: 10)
                s.ball(0.030, 0.112, 0.152, 0, c.white, sx: 0.9, seg: 9)
                s.ball(0.017, 0.140, 0.145, 0, c.white, sx: 1.3, seg: 7)
                s.ball(0.007, 0.161, 0.149, 0, c.ink, seg: 5)
                for k in [Float(-1), 1] { s.cone(0.013, 0.002, 0.036, 0.082, 0.186, k * 0.022, c.accent.shade(-0.2), seg: 5); s.ball(0.005, 0.131, 0.167, k * 0.015, c.ink, seg: 4) }
                for (dx, dz, w) in [(Float(-0.055), Float(-0.022), Float(1)), (-0.055, 0.022, -1), (0.055, -0.022, -1), (0.055, 0.022, 1)] { s.rod(V3(dx, 0.085, dz), V3(dx + w * step, 0.004, dz), 0.011, c.white, seg: 6) }
                s.rod(V3(-0.075, 0.12, 0), V3(-0.115, 0.19, 0), 0.017, c.accent)
                s.ball(0.020, -0.105, 0.198, 0, c.white, seg: 7)
                s.ring(0.046, 0.007, 0.035, 0.108, 0, c.main, seg: 12)
            }
        }
        dog(0.08, -0.05, 0.022); dog(0.10, 0.17, -0.022); dog(0.48, -0.05, -0.022); dog(0.50, 0.17, 0.022)
        s.rod(V3(-0.19, 0.13, 0.06), V3(0.62, 0.125, 0.06), 0.005, c.main.shade(-0.3), seg: 4)
        for (x, z) in [(Float(0.10), Float(-0.05)), (0.12, 0.17), (0.50, -0.05), (0.52, 0.17)] { s.rod(V3(x, 0.14, z), V3(x + 0.05, 0.126, 0.06), 0.004, c.main.shade(-0.3), seg: 4) }
        for (x, z, k) in [(Float(-0.82), Float(-0.32), Float(1.2)), (-0.50, -0.36, 0.9), (0.28, -0.36, 1.0), (0.80, -0.32, 1.35)] { snowyPine(s, c, x, 0.034, z, k) }
        s.cyl(0.010, 0.24, 0.84, 0.034, 0.34, c.wood, seg: 6)
        s.box(0.16, 0.055, 0.016, 0.83, 0.20, 0.35, c.wood.shade(0.3), bevel: 0.003)
        s.box(0.08, 0.008, 0.019, 0.83, 0.224, 0.35, c.ink, bevel: 0)
        for (x, z) in [(Float(-0.84), Float(0.34)), (0.16, 0.40)] { s.ball(0.07, x, 0.030, z, c.snow, sy: 0.5, seg: 9) }
    }

    private static func frozenRink(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.snow)
        func oval(_ k: Float) -> [(x: Float, z: Float)] { (0..<32).map { let a = Float($0) / 32 * 2 * .pi; return (cos(a) * 0.80 * k, sin(a) * 0.66 * k + 0.16) } }
        s.plate(oval(1), 0.030, 0.030, c.second)
        s.plate(oval(0.95), 0.050, 0.012, c.main.finished(.gloss))
        for (a, r) in [(Float(0.4), Float(0.34)), (2.5, 0.26), (4.4, 0.30)] { for k in 0..<7 { let p = a + Float(k) * 0.16, q = a + Float(k + 1) * 0.16; s.rod(V3(cos(p) * r * 1.3, 0.0625, 0.16 + sin(p) * r), V3(cos(q) * r * 1.3, 0.0625, 0.16 + sin(q) * r), 0.0025, c.white, seg: 3) } }
        for i in 0..<20 { let a = Float(i) / 20 * 2 * .pi; if i == 15 || i == 14 { continue }; s.cyl(0.008, 0.10, cos(a) * 0.79, 0.045, sin(a) * 0.65 + 0.16, c.wood, seg: 5); let b = Float(i + 1) / 20 * 2 * .pi; if i != 13 { s.rod(V3(cos(a) * 0.79, 0.135, sin(a) * 0.65 + 0.16), V3(cos(b) * 0.79, 0.135, sin(b) * 0.65 + 0.16), 0.007, c.wood, seg: 4) } }
        // 中央大樹
        s.at(0, 0.055, 0.16) {
            s.cyl(0.16, 0.035, 0, 0, 0, c.snow, seg: 18)
            s.cyl(0.032, 0.10, 0, 0.03, 0, c.wood, seg: 8)
            for i in 0..<5 {
                let r: Float = 0.235 - Float(i) * 0.040, y: Float = 0.10 + Float(i) * 0.125
                s.cone(r, r * 0.30, 0.17, 0, y, 0, IslePaint(0.20, 0.46, 0.38).shade(Float(i) * 0.05), seg: 14)
                for k in 0..<7 { let a = Float(k) / 7 * 2 * .pi + Float(i) * 0.5; s.ball(0.018, cos(a) * r * 0.90, y + 0.024, sin(a) * r * 0.90, c.lit([c.vermilion, c.accent, c.main, c.white][(k + i) % 4], day: 0.25), seg: 6) }
            }
            s.star(0.080, 0, 0.84, 0, c.lit(c.accent, day: 0.4), thick: 0.022)
        }
        // 溜冰的人
        for (i, p) in [(Float(-0.46), Float(0.22), Float(0.5)), (0.42, 0.36, -1.0), (0.30, -0.16, 2.0), (-0.22, 0.56, 1.2), (-0.34, -0.14, 2.8)].enumerated() {
            let coat = [c.vermilion, IslePaint(0.28, 0.52, 0.84), c.accent, IslePaint(0.40, 0.68, 0.50), c.pink][i]
            s.at(p.0, 0.062, p.1, yaw: p.2, pitch: 0.14) {
                s.rod(V3(-0.012, 0.055, 0), V3(-0.014, 0.004, 0.01), 0.010, c.ink); s.rod(V3(0.012, 0.055, 0), V3(0.022, 0.030, -0.05), 0.010, c.ink)
                s.cone(0.036, 0.022, 0.075, 0, 0.045, 0, coat, seg: 9); s.ball(0.024, 0, 0.140, 0, IslePaint(0.99, 0.86, 0.74), seg: 8); s.ball(0.026, 0, 0.150, -0.003, coat.shade(-0.2), seg: 8); s.ball(0.009, 0, 0.180, 0, c.white, seg: 5)
                for k in [Float(-1), 1] { s.rod(V3(k * 0.02, 0.105, 0), V3(k * 0.065, 0.095, 0.01), 0.008, coat) }
            }
        }
        // 租鞋小屋
        let b = s.block(0.50, 0.28, 0.28, -0.48, 0.035, -0.72, c.wood.shade(0.15))
        s.face(b) { s.box(0.30, 0.13, 0.014, 0, 0.12, 0, c.window, bevel: 0); s.box(0.34, 0.016, 0.07, 0, 0.11, 0.01, c.wood, bevel: 0); s.box(0.50, 0.03, 0.012, 0, 0.0, 0, c.darkWood, bevel: 0) }
        s.windows(b, c, cols: 1, w: 0.10, h: 0.10, base: 0.12, sides: [.right, .left, .back])
        snowRoof(s, b, 0.14, c, wall: c.wood.shade(0.15), over: 0.05)
        for (x, z, k) in [(Float(0.74), Float(-0.76), Float(1.5)), (0.44, -0.80, 1.1), (0.10, -0.82, 1.3), (-0.84, 0.82, 0.9), (0.84, 0.82, 0.9)] { snowyPine(s, c, x, 0.034, z, k) }
        for (x, z) in [(Float(-0.86), Float(-0.32)), (0.86, -0.36)] { s.lamp(c, x, 0.034, z, h: 0.50) }
        s.bulbs(V3(-0.86, 0.54, -0.32), V3(0, 0.885, 0.16), 9, [c.bulb], sag: 0.08)
        s.bulbs(V3(0.86, 0.54, -0.36), V3(0, 0.885, 0.16), 9, [c.bulb], sag: 0.08)
    }

    private static func skiLift(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.snow.shade(-0.04))
        // 雪坡：左高右低
        let ridge: [(x: Float, h: Float)] = [(-1.44, 0.42), (-1.10, 0.44), (-0.70, 0.34), (-0.20, 0.20), (0.35, 0.09), (0.85, 0.045)]
        for i in 0..<(ridge.count - 1) {
            let a = ridge[i], b = ridge[i + 1], z0: Float = -0.44, z1: Float = 0.44, base: Float = 0.02
            func p(_ r: (x: Float, h: Float), _ z: Float) -> V3 { V3(r.x, r.h, z) }
            s.polygon([p(a, z1), p(b, z1), p(b, z0), p(a, z0)], c.snow)
            s.polygon([V3(a.x, base, z1), V3(b.x, base, z1), p(b, z1), p(a, z1)], IslePaint(0.74, 0.84, 0.94))
            s.polygon([V3(b.x, base, z0), V3(a.x, base, z0), p(a, z0), p(b, z0)], c.snow.shade(-0.14))
            if i == 0 { s.polygon([V3(a.x, base, z0), V3(a.x, base, z1), p(a, z1), p(a, z0)], c.snow.shade(-0.12)) }
        }
        func ground(_ x: Float) -> Float { for i in 0..<(ridge.count - 1) where x >= ridge[i].x && x <= ridge[i + 1].x { let t = (x - ridge[i].x) / (ridge[i + 1].x - ridge[i].x); return ridge[i].h + (ridge[i + 1].h - ridge[i].h) * t }; return 0.035 }
        for i in 0..<9 { let x: Float = -1.36 + Float(i) * 0.15, r: Float = 0.055 - Float(i) * 0.003; s.ball(r, x, 0.045 + Float(i % 3) * 0.05 * (1 - Float(i) / 9), 0.425, c.stone.shade(Float(i % 3) * 0.10 - 0.12), sz: 0.4, seg: 7) }
        // 纜線與塔架
        let z: Float = -0.20
        let towers: [(Float, Float)] = [(-1.12, 1.02), (-0.15, 0.78), (1.05, 0.52)]
        for t in towers { s.cone(0.032, 0.020, t.1 - ground(t.0) + 0.02, t.0, ground(t.0) - 0.02, z, c.steel, seg: 10); s.box(0.05, 0.030, 0.34, t.0, t.1 - 0.01, z, c.main, bevel: 0.005); for k in [Float(-0.15), 0.15] { s.disc(0.032, 0.02, t.0, t.1, z + k - 0.01, c.ink, seg: 10) } }
        for k in [Float(-0.15), 0.15] { for i in 0..<2 { s.rod(V3(towers[i].0, towers[i].1 + 0.03, z + k), V3(towers[i + 1].0, towers[i + 1].1 + 0.03, z + k), 0.005, c.ink, seg: 4) } }
        func chair(_ x: Float, _ k: Float, _ paint: IslePaint, rider: Bool) {
            let i = x < towers[1].0 ? 0 : 1, t = (x - towers[i].0) / (towers[i + 1].0 - towers[i].0), y = towers[i].1 + (towers[i + 1].1 - towers[i].1) * t + 0.03
            s.rod(V3(x, y, z + k), V3(x, y - 0.17, z + k), 0.005, c.steel, seg: 4)
            s.box(0.020, 0.075, 0.13, x - 0.030, y - 0.245, z + k, paint, bevel: 0.004); s.box(0.060, 0.014, 0.13, x, y - 0.250, z + k, paint, bevel: 0)
            s.rod(V3(x, y - 0.17, z + k), V3(x - 0.028, y - 0.17, z + k), 0.005, c.steel, seg: 4)
            if rider { s.ball(0.030, x, y - 0.205, z + k, IslePaint(0.28, 0.52, 0.84), sy: 1.2, seg: 8); s.ball(0.021, x, y - 0.155, z + k, IslePaint(0.99, 0.86, 0.74), seg: 7); s.box(0.10, 0.006, 0.012, x + 0.05, y - 0.315, z + k, c.accent, bevel: 0); s.rod(V3(x + 0.02, y - 0.235, z + k), V3(x + 0.045, y - 0.312, z + k), 0.009, c.ink) }
        }
        chair(-0.82, 0.15, c.main, rider: true); chair(-0.46, 0.15, c.accent, rider: false); chair(0.20, 0.15, c.main, rider: true); chair(0.66, 0.15, c.accent, rider: true)
        chair(-0.62, -0.15, c.accent, rider: false); chair(0.42, -0.15, c.main, rider: false)
        // 山下車站
        let b = s.block(0.36, 0.26, 0.28, 1.22, 0.035, 0.18, c.wood.shade(0.1))
        s.face(b) { s.door(c, -0.07, 0.10, 0.18, c.main); s.window(c, 0.09, 0.09, 0.10, 0.10) }
        s.windows(b, c, cols: 1, w: 0.10, h: 0.10, base: 0.09, sides: [.right, .left, .back])
        snowRoof(s, b, 0.14, c, wall: c.wood.shade(0.1), over: 0.05)
        // 滑雪的人與旗門
        for (i, p) in [(Float(-0.84), Float(0.20)), (-0.06, 0.28), (0.44, 0.10)].enumerated() {
            let coat = [c.main, IslePaint(0.40, 0.72, 0.56), c.pink][i], slope = atan2(ground(p.0 - 0.05) - ground(p.0 + 0.05), 0.1)
            s.at(p.0, ground(p.0) + 0.004, p.1, roll: -slope) { for k in [Float(-0.018), 0.018] { s.box(0.17, 0.006, 0.014, 0, 0, k, c.accent, bevel: 0); s.rod(V3(0, 0.004, k), V3(-0.01, 0.06, k), 0.009, c.ink) }; s.at(-0.01, 0.05, 0, roll: -0.3) { s.cone(0.032, 0.024, 0.07, 0, 0, 0, coat, seg: 8); s.ball(0.023, 0, 0.088, 0, IslePaint(0.99, 0.86, 0.74), seg: 8); s.ball(0.025, -0.003, 0.096, 0, coat.shade(-0.25), seg: 8); for k in [Float(-1), 1] { s.rod(V3(0.01, 0.05, k * 0.025), V3(0.06, 0.02, k * 0.045), 0.007, coat); s.rod(V3(0.06, 0.03, k * 0.045), V3(-0.03, -0.06, k * 0.055), 0.003, c.steel, seg: 4) } } }
        }
        for (i, p) in [(Float(-0.58), Float(0.36)), (-0.34, 0.14), (0.18, 0.36)].enumerated() { s.flag(p.0, ground(p.0), p.1, c.white, i % 2 == 0 ? c.main : IslePaint(0.28, 0.52, 0.84), h: 0.17) }
        for (x, zz, k) in [(Float(-1.34), Float(0.22), Float(1.0)), (-1.34, -0.34, 1.2), (0.02, -0.40, 0.0), (0.76, 0.32, 0.9), (-1.06, 0.36, 0.8)] where k > 0 { snowyPine(s, c, x, ground(x) - 0.01, zz, k) }
    }

    private static func pineLodge(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.snow)
        // A 字屋
        let x: Float = -0.04, z: Float = -0.12, w: Float = 0.31, h: Float = 0.78, d: Float = 0.27
        s.box(0.70, 0.06, 0.62, x, 0.033, z, c.stone, bevel: 0.01)
        s.at(x, 0.09, z, yaw: .pi / 2) {
            s.prism([(-w, 0), (w, 0), (0, h)], from: -d, to: d, c.main)
            for side in [Float(1), -1] {
                s.prism([(side * (w + 0.03), -0.05), (side * (w + 0.065), -0.05), (0, h + 0.10), (0, h + 0.02)], from: -d - 0.055, to: d + 0.055, c.darkWood)
                s.prism([(side * (w + 0.064), -0.030), (side * (w + 0.105), -0.020), (0, h + 0.17), (0, h + 0.10)], from: -d - 0.045, to: d + 0.045, c.snow)
            }
        }
        for (k, yaw) in [Float(0), .pi].enumerated() {
            s.at(x, 0.09, z, yaw: yaw) { s.at(0, 0, d) {
                for i in 0..<7 { let y: Float = 0.06 + Float(i) * 0.09; s.box(2 * w * (1 - y / h) - 0.03, 0.006, 0.006, 0, y, 0, c.main.shade(-0.22), bevel: 0) }
                if k == 0 { s.door(c, 0, 0.13, 0.20, c.accent.shade(-0.35), step: false); for dx in [Float(-0.16), 0.16] { s.window(c, dx, 0.07, 0.08, 0.10) } } else { s.window(c, 0, 0.06, 0.16, 0.12) }
                // 三角大窗
                s.prism([(0, 0.27), (0.004, 0.27), (0.004, 0.28)], from: -0.01, to: 0.01, c.white)
                s.polygon([V3(-0.155, 0.285, 0.012), V3(0.155, 0.285, 0.012), V3(0, 0.66, 0.012)], c.white)
                s.polygon([V3(-0.125, 0.303, 0.016), V3(0.125, 0.303, 0.016), V3(0, 0.606, 0.016)], c.window)
                s.box(0.012, 0.32, 0.020, 0, 0.29, 0, c.white, bevel: 0)
                s.box(0.17, 0.012, 0.020, 0, 0.40, 0, c.white, bevel: 0)
            } }
        }
        s.at(x, 0.09, z + d) { s.balcony(c, 0, 0.235, 0.30, 0.08, c.wood.shade(0.2), floor: c.wood) }
        s.chimney(0.10, 0.60, -0.24, c.stone.shade(-0.1), h: 0.28)
        s.box(0.10, 0.018, 0.10, 0.10, 0.895, -0.24, c.snow, bevel: 0.006)
        s.steps(x, 0.19, 0.22, 0.05, 2, c.stone.shade(0.1), y: 0.033)
        // 柴堆與圍火
        for r in 0..<3 { for k in 0..<(4 - r) { s.disc(0.028, 0.14, 0.30, 0.066 + Float(r) * 0.048, 0.0 + Float(k) * 0.055 + Float(r) * 0.027, c.wood.shade(Float((k + r) % 2) * 0.14), seg: 8) } }
        s.ring(0.062, 0.020, 0.26, 0.040, 0.34, c.stone, flat: true, seg: 9)
        for i in 0..<3 { let a = Float(i) * 2.1; s.rod(V3(0.26 + cos(a) * 0.045, 0.045, 0.34 + sin(a) * 0.045), V3(0.26, 0.10, 0.34), 0.011, c.darkWood) }
        s.cone(0.032, 0.002, 0.09, 0.26, 0.055, 0.34, c.lit(IslePaint(1, 0.58, 0.20), day: 0.6), seg: 7)
        snowyPine(s, c, -0.36, 0.034, 0.30, 1.1)
        snowyPine(s, c, 0.35, 0.034, -0.33, 1.1)
        snowyPine(s, c, -0.38, 0.034, -0.36, 0.85)
    }

    private static func auroraDome(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.snow)
        func dome(_ x: Float, _ z: Float, _ r: Float) {
            s.cyl(r * 1.10, 0.055, x, 0.033, z, c.wood, seg: 20)
            s.cyl(r * 1.0, 0.014, x, 0.085, z, c.wood.shade(0.3), seg: 20)
            // 床與燈
            s.box(r * 0.95, 0.060, r * 0.70, x, 0.095, z - r * 0.14, c.wood.shade(-0.1), bevel: 0.006)
            s.box(r * 0.90, 0.035, r * 0.66, x, 0.150, z - r * 0.14, c.white, bevel: 0.014)
            s.box(r * 0.50, 0.012, r * 0.67, x + r * 0.20, 0.182, z - r * 0.14, c.accent, bevel: 0.005)
            for k in [Float(-0.16), 0.16] { s.box(r * 0.20, 0.030, r * 0.24, x - r * 0.32, 0.180, z - r * 0.14 + k * r, c.cream, bevel: 0.012) }
            s.cyl(0.020, 0.05, x - r * 0.1, 0.097, z + r * 0.52, c.wood, seg: 8); s.ball(0.026, x - r * 0.1, 0.168, z + r * 0.52, c.bulb, seg: 8)
            // 三角格玻璃罩
            let rings: [(Float, Int)] = [(0, 10), (0.36, 10), (0.76, 8), (1.16, 5)]
            func node(_ k: Int, _ i: Int) -> V3 { let a = rings[k]; let t = (Float(i) + (k % 2 == 0 ? 0 : 0.5)) / Float(a.1) * 2 * .pi; return V3(x + cos(a.0) * cos(t) * r, 0.095 + sin(a.0) * r, z + cos(a.0) * sin(t) * r) }
            for k in 0..<3 {
                for i in 0..<rings[k].1 {
                    if k > 0 { s.rod(node(k, i), node(k, (i + 1) % rings[k].1), 0.007, c.main, seg: 5) }
                    let n = rings[k + 1].1, near = Float(i) / Float(rings[k].1) * Float(n)
                    s.rod(node(k, i), node(k + 1, Int(near) % n), 0.007, c.main, seg: 5)
                    s.rod(node(k, i), node(k + 1, (Int(near) + n - 1) % n), 0.007, c.main, seg: 5)
                }
            }
            for i in 0..<5 { s.rod(node(3, i), node(3, (i + 1) % 5), 0.007, c.main, seg: 5); s.rod(node(3, i), V3(x, 0.095 + r, z), 0.007, c.main, seg: 5) }
            s.ball(r * 0.97, x, 0.095, z, c.glass, from: 0.5, to: 1, seg: 24)
            s.at(x, 0.085, z + r * 0.94) { s.archway(0.12, 0.10, 0.025, 0.09, c.wood, seg: 8); s.box(0.12, 0.155, 0.020, 0, 0, 0, c.second.shade(-0.35), bevel: 0) }
        }
        dome(-0.52, -0.10, 0.34)
        dome(0.44, -0.06, 0.27)
        // 極光：天空飄著的光帶
        s.setLoop(6)
        s.moving(.bob(height: 0.035), 0, 0.9, 0) {
            for (band, (height, depth, paint)) in [(Float(0.92), Float(-0.34), c.second), (Float(1.02), Float(-0.26), c.accent), (Float(0.86), Float(-0.18), IslePaint(0.36, 0.82, 0.92))].enumerated() {
                let glow = paint.glowing(0.75).faded(0.42), n = 22
                func at(_ i: Int) -> V3 { let t = Float(i) / Float(n); return V3(-0.86 + 1.72 * t, height - 0.9 + sin(t * 7 + Float(band) * 1.7) * 0.05, depth + sin(t * 5.2 + Float(band)) * 0.055) }
                for i in 0..<n {
                    let a = at(i), b = at(i + 1), fade = sin(Float(i) / Float(n) * .pi), u0 = V3(0, 0.05 + 0.20 * fade, 0), u1 = V3(0, 0.05 + 0.20 * sin(Float(i + 1) / Float(n) * .pi), 0)
                    s.polygon([a, b, b + u1, a + u0], glow.shade(Float(i % 2) * 0.06)); s.polygon([a + u0, b + u1, b, a], glow.shade(Float(i % 2) * 0.06))
                }
            }
        }
        for i in 0..<6 { s.box(0.12, 0.010, 0.07, -0.30 + Float(i) * 0.145, 0.034, 0.34 + Float(i % 2) * 0.02, c.wood.shade(Float(i % 2) * 0.12), bevel: 0.002) }
        for x in [Float(-0.05), 0.78] { s.cyl(0.006, 0.14, x, 0.034, 0.26, c.iron, seg: 5); s.ball(0.022, x, 0.19, 0.26, c.bulb, seg: 7) }
        snowyPine(s, c, 0.82, 0.034, -0.32, 1.25); snowyPine(s, c, -0.02, 0.034, -0.34, 1.0); snowyPine(s, c, 0.84, 0.034, 0.06, 0.8); snowyPine(s, c, -0.88, 0.034, 0.34, 0.9)
    }

    private static func icePalace(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.corner, c.snow)
        let ice = c.main.finished(.gloss), deep = c.second.finished(.gloss)
        func spire(_ x: Float, _ z: Float, _ r: Float, _ h: Float, _ tip: Float, y: Float = 0.03) {
            s.cone(r * 1.16, r, 0.06, x, y, z, ice.shade(-0.08), seg: 8)
            s.cone(r, r * 0.88, h, x, y + 0.05, z, ice, seg: 8)
            s.cone(r * 1.10, r * 1.16, 0.035, x, y + h + 0.03, z, c.accent, seg: 8)
            s.cone(r * 1.08, 0.004, tip, x, y + h + 0.060, z, deep, seg: 8)
            s.ball(r * 0.15, x, y + h + 0.06 + tip, z, c.lit(c.accent, day: 0.3), seg: 7)
            for i in 0..<4 { s.at(x, y + h * 0.58, z, yaw: Float(i) * .pi / 2 + .pi / 8) { s.at(0, 0, r * 0.89) { s.window(c, 0, 0, r * 0.42, r * 0.85, .arch, frame: c.accent) } } }
        }
        let hall = s.block(0.96, 0.46, 0.66, -0.34, 0.035, -0.50, ice, bevel: 0.03)
        s.windows(hall, c, cols: 3, w: 0.12, h: 0.24, base: 0.14, .arch, sides: [.back, .left], frame: c.accent)
        let front = s.block(0.46, 0.60, 0.34, -0.40, 0.035, -0.14, ice.shade(0.12), bevel: 0.03)
        s.face(front) {
            s.at(0, 0, 0) { s.archway(0.20, 0.17, 0.040, 0.05, c.accent, seg: 10); s.box(0.20, 0.17, 0.018, 0, 0, 0, deep.shade(-0.2), bevel: 0); s.disc(0.10, 0.018, 0, 0.17, -0.009, deep.shade(-0.2), seg: 18); s.box(0.007, 0.26, 0.024, 0, 0, 0, c.accent, bevel: 0) }
            // 雪花玫瑰窗
            s.disc(0.088, 0.016, 0, 0.46, 0, c.accent, seg: 22); s.disc(0.072, 0.022, 0, 0.46, 0, c.window, seg: 22)
            for i in 0..<3 { s.at(0, 0.46, 0.011, roll: Float(i) * .pi / 3) { s.box(0.008, 0.14, 0.016, 0, -0.07, 0, c.white, bevel: 0) } }
        }
        s.gableRoof(front, 0.20, deep, wall: ice.shade(0.12), over: 0.04, alongZ: true)
        s.hipRoof(hall, 0.20, deep, over: 0.03, top: 0.5)
        spire(-0.46, -0.58, 0.155, 0.96, 0.52)
        spire(-0.82, -0.78, 0.105, 0.66, 0.40)
        spire(-0.82, -0.20, 0.090, 0.52, 0.34)
        spire(0.08, -0.78, 0.105, 0.72, 0.42)
        // 右翼
        let wing = s.block(0.66, 0.32, 0.42, 0.44, 0.035, -0.52, ice.shade(0.06), bevel: 0.024)
        s.windows(wing, c, cols: 4, w: 0.09, h: 0.17, base: 0.08, .arch, sides: [.front, .back], frame: c.accent)
        s.parapet(wing, c.accent, floor: c.snow, h: 0.05, over: 0.012)
        for i in 0..<7 { s.cone(0.022, 0.002, 0.09, 0.16 + Float(i) * 0.093, wing.top + 0.045, -0.315, deep, seg: 5) }
        spire(0.82, -0.52, 0.110, 0.50, 0.36)
        // 前庭：冰晶大道與噴泉
        s.box(0.24, 0.006, 0.66, -0.40, 0.034, 0.38, c.main.finished(.gloss), bevel: 0)
        for i in 0..<4 { for k in [Float(-1), 1] { let z: Float = 0.16 + Float(i) * 0.20; s.cone(0.026, 0.030, 0.09 + Float(i % 2) * 0.03, -0.40 + k * 0.19, 0.034, z, deep.shade(0.2), seg: 6); s.cone(0.030, 0.002, 0.06, -0.40 + k * 0.19, 0.124 + Float(i % 2) * 0.03, z, deep.shade(0.45), seg: 6) } }
        s.cyl(0.11, 0.035, -0.74, 0.034, 0.46, c.accent, seg: 12)
        for (h, r) in [(Float(0.30), Float(0.030)), (0.20, 0.024), (0.18, 0.022)] { let k = h > 0.25 ? Float(0) : (h > 0.19 ? 0.05 : -0.05); s.cone(r, 0.002, h, -0.74 + k, 0.065, 0.46 + abs(k) * 0.5, deep.shade(0.3), seg: 6) }
        for (x, z, k) in [(Float(-0.82), Float(0.82), Float(1.1)), (-0.14, 0.84, 0.9), (-0.84, 0.14, 0.8), (0.34, -0.12, 0.7), (0.86, -0.14, 0.9)] { snowyPine(s, c, x, 0.034, z, k) }
    }
}
