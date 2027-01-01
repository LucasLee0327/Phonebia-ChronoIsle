import Foundation

/// 森之低語：苔蘚、鹿與不說話的大樹。
extension IsleSeriesArt {
    static let sylvan: [IsleSeriesArt] = [
        IsleSeriesArt(.sylvan, "firefly_log", "螢火倒木", .ed1Common, .single, "#8A6242", "#6FA35A", "#E8F58A", "把燈關掉，才看得見它們", fireflyLog),
        IsleSeriesArt(.sylvan, "bear_den", "小熊的洞", .ed1Common, .single, "#8D939E", "#8C5A3C", "#F2B84B", "蜂蜜在左邊，棉被在右邊", bearDen),
        IsleSeriesArt(.sylvan, "squirrel_post", "松鼠郵局", .ed1Common, .single, "#A56B3F", "#C9853F", "#D9533F", "信件有時候會遲到，因為藏起來忘了", squirrelPost),
        IsleSeriesArt(.sylvan, "moss_bridge", "苔石小橋", .ed1Common, .duo, "#8F978F", "#7BAE62", "#63B7D6", "走過去只要七步，可以走很久", mossBridge),
        IsleSeriesArt(.sylvan, "owl_hollow", "貓頭鷹樹洞", .ed2Craft, .single, "#7A5A40", "#5A8F55", "#F6C453", "夜裡有問題，可以來問牠", owlHollow),
        IsleSeriesArt(.sylvan, "deer_glade", "林間的鹿", .ed2Craft, .duo, "#B97A48", "#79B064", "#F8F1DC", "牠抬頭看了你一眼，又低下頭吃草", deerGlade),
        IsleSeriesArt(.sylvan, "canopy_walk", "樹冠步道", .ed3Landmark, .trio, "#8C6242", "#4F9A5B", "#F6D27A", "和鳥站在同樣的高度，想一想明天", canopyWalk),
        IsleSeriesArt(.sylvan, "spirit_tree", "千年神木", .ed4Wonder, .square, "#7B5B45", "#5FAE6E", "#BDF0D4", "一千圈年輪，一圈都沒有跳過", spiritTree),
    ]

    private static func shrooms(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ cap: IslePaint) {
        for (dx, dz, m) in [(Float(0), Float(0), Float(1)), (0.040, 0.014, 0.7), (-0.022, 0.034, 0.6)] {
            s.cone(0.010 * k * m, 0.008 * k * m, 0.050 * k * m, x + dx * k, y, z + dz * k, IslePaint(0.97, 0.93, 0.85), seg: 6)
            s.ball(0.032 * k * m, x + dx * k, y + 0.046 * k * m, z + dz * k, cap, sy: 0.8, from: 0.5, to: 1, seg: 10)
            s.cyl(0.031 * k * m, 0.003, x + dx * k, y + 0.045 * k * m, z + dz * k, IslePaint(0.97, 0.93, 0.85), seg: 10)
        }
    }

    private static func ferns(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        for i in 0..<7 { s.at(x, y, z, yaw: Float(i) * 0.9) { s.rod(V3(0, 0, 0), V3(0.045 * k, 0.07 * k, 0), 0.005, c.leaf, seg: 4); s.ball(0.042 * k, 0.072 * k, 0.066 * k, 0, c.leaf.shade(Float(i % 2) * 0.12 - 0.04), sy: 0.22, sz: 0.42, seg: 7) } }
    }

    private static func fireflyLog(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(4)
        let bark = c.main
        s.pad(.single, c.second)
        // 空心倒木
        s.at(-0.02, 0.165, -0.04, yaw: 0.16 + .pi / 2) {
            for i in 0..<14 { let a0 = Float(i) / 14 * 2 * .pi, a1 = Float(i + 1) / 14 * 2 * .pi, r: Float = 0.145, q: Float = 0.108, h: Float = 0.34
                let o0 = V3(cos(a0) * r, sin(a0) * r, 0), o1 = V3(cos(a1) * r, sin(a1) * r, 0), i0 = V3(cos(a0) * q, sin(a0) * q, 0), i1 = V3(cos(a1) * q, sin(a1) * q, 0), f = V3(0, 0, h), b = V3(0, 0, -h)
                s.polygon([o0 + f, o0 + b, o1 + b, o1 + f], bark.shade(Float(i % 3) * 0.07 - 0.07)); s.polygon([i1 + f, i1 + b, i0 + b, i0 + f], bark.shade(-0.45))
                s.polygon([i0 + f, o0 + f, o1 + f, i1 + f], bark.shade(0.35)); s.polygon([i1 + b, o1 + b, o0 + b, i0 + b], bark.shade(0.35)) }
            s.rod(V3(0.02, 0.12, -0.10), V3(0.10, 0.28, -0.16), 0.032, bark)
            s.cyl(0.026, 0.006, 0.104, 0.276, -0.162, bark.shade(0.35), seg: 8)
            for i in 0..<9 { let a: Float = 1.2 + Float(i % 3) * 0.38; s.ball(0.060, cos(a) * 0.136, sin(a) * 0.136, -0.27 + Float(i) * 0.068, c.second.shade(Float(i % 2) * 0.14 - 0.05), sy: 0.5, seg: 8) }
        }
        shrooms(s, 0.12, 0.298, -0.05, 1.0, c.vermilion); shrooms(s, -0.30, 0.034, 0.24, 1.3, c.vermilion); shrooms(s, 0.34, 0.034, 0.18, 1.0, IslePaint(0.90, 0.66, 0.38))
        ferns(s, c, 0.32, 0.034, -0.32, 1.2); ferns(s, c, -0.34, 0.034, -0.32, 1.3); ferns(s, c, 0.06, 0.034, 0.34, 0.9)
        s.cyl(0.075, 0.07, 0.28, 0.034, 0.36, bark, seg: 11); s.cyl(0.066, 0.005, 0.28, 0.104, 0.36, bark.shade(0.4), seg: 11); s.ring(0.036, 0.004, 0.28, 0.110, 0.36, bark.shade(0.1), flat: true, seg: 14)
        for (k, lift) in [Float(0.03), 0.05].enumerated() {
            s.moving(.bob(height: lift), 0, 0.42, 0) { for i in 0..<7 { let a = Float(i * 2 + k) * 1.9; s.ball(0.012, cos(a) * (0.12 + Float(i) * 0.038), Float((i * 5 + k) % 7) * 0.055 - 0.16, sin(a) * (0.12 + Float(i) * 0.038), c.accent.glowing(0.9), seg: 6) } }
        }
    }

    private static func bearDen(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        for (x, y, z, r) in [(Float(-0.06), Float(0.10), Float(-0.16), Float(0.29)), (-0.28, 0.08, -0.06, 0.15), (0.20, 0.07, -0.14, 0.19), (-0.02, 0.30, -0.24, 0.17), (0.12, 0.05, -0.30, 0.15)] { s.ball(r, x, y, z, c.main.shade((x + z) * 0.25), sy: 0.9, from: 0.34, to: 1, seg: 9) }
        for (x, y, z, r) in [(Float(-0.04), Float(0.395), Float(-0.18), Float(0.16)), (-0.27, 0.19, -0.08, 0.10), (0.21, 0.21, -0.16, 0.12), (0.02, 0.450, -0.26, 0.12)] { s.ball(r, x, y, z, c.leaf.shade(y * 0.3 - 0.1), sy: 0.42, seg: 11) }
        // 洞口
        s.at(-0.05, 0.034, 0.10) { s.archway(0.21, 0.12, 0.045, 0.10, c.main.shade(0.12), seg: 9); s.box(0.21, 0.12, 0.05, 0, 0, 0, c.ink, bevel: 0); s.disc(0.105, 0.05, 0, 0.12, -0.025, c.ink, seg: 16) }
        // 探頭的熊
        func bear(_ x: Float, _ z: Float, _ k: Float, _ yaw: Float, body: Bool) {
            s.at(x, 0.034, z, yaw: yaw) { let fur = c.second
                if body { s.ball(0.088 * k, 0, 0.085 * k, 0, fur, seg: 13); s.ball(0.058 * k, 0, 0.080 * k, 0.045 * k, fur.shade(0.35), seg: 11); for e in [Float(-1), 1] { s.ball(0.032 * k, e * 0.060 * k, 0.026 * k, 0.065 * k, fur.shade(-0.06), seg: 8); s.ball(0.028 * k, e * 0.080 * k, 0.105 * k, 0.035 * k, fur.shade(-0.06), sy: 1.4, seg: 8) } }
                let y: Float = body ? 0.205 * k : 0.10 * k
                s.ball(0.074 * k, 0, y, 0.01 * k, fur, seg: 14); s.ball(0.034 * k, 0, y - 0.016 * k, 0.070 * k, fur.shade(0.35), seg: 10); s.ball(0.013 * k, 0, y - 0.002 * k, 0.102 * k, c.ink, seg: 7)
                for e in [Float(-1), 1] { s.ball(0.027 * k, e * 0.056 * k, y + 0.060 * k, 0, fur, seg: 9); s.ball(0.015 * k, e * 0.056 * k, y + 0.062 * k, 0.018 * k, fur.shade(0.35), seg: 7); s.ball(0.009 * k, e * 0.028 * k, y + 0.018 * k, 0.073 * k, c.ink, seg: 6) }
            }
        }
        bear(0.20, 0.25, 1.0, 0.15, body: true); bear(-0.05, 0.15, 0.95, 0, body: false)
        // 蜂蜜罐與蜂窩
        s.lathe([(0.034, 0), (0.050, 0.03), (0.046, 0.065), (0.034, 0.078)], 0.07, 0.034, 0.34, IslePaint(0.86, 0.60, 0.34), seg: 14); s.cyl(0.031, 0.012, 0.07, 0.104, 0.34, c.accent.finished(.gloss), seg: 12); s.ball(0.014, 0.098, 0.096, 0.362, c.accent.finished(.gloss), sy: 1.6, seg: 7)
        s.tree(c, -0.36, 0.034, 0.24, 0.85); for i in 0..<3 { s.cyl(0.046 - Float(abs(i - 1)) * 0.012, 0.030, -0.27, 0.215 + Float(i) * 0.030, 0.30, c.accent.shade(Float(i) * 0.06 - 0.1), seg: 10) }; s.rod(V3(-0.27, 0.30, 0.30), V3(-0.31, 0.38, 0.27), 0.006, c.wood, seg: 4)
        for (x, y, z) in [(Float(-0.21), Float(0.30), Float(0.36)), (-0.25, 0.21, 0.37)] { s.rod(V3(-0.27, y - 0.02, 0.32), V3(x, y, z), 0.0015, c.accent, seg: 3); s.ball(0.010, x, y, z, c.gold, sx: 1.4, seg: 6) }
        ferns(s, c, 0.38, 0.034, 0.02, 1.0); s.bush(c, 0.38, 0.034, -0.36, 0.06); shrooms(s, -0.14, 0.034, 0.32, 0.9, c.vermilion)
    }

    private static func squirrelPost(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        // 大橡果小屋
        s.at(-0.10, 0.034, -0.12) {
            s.cone(0.16, 0.12, 0.05, 0, 0, 0, c.wood, seg: 12)
            s.lathe([(0.10, 0.03), (0.20, 0.09), (0.245, 0.20), (0.245, 0.34), (0.22, 0.41)], 0, 0, 0, c.second, seg: 26, bands: (0..<26).map { c.second.shade($0 % 2 == 0 ? 0.04 : -0.05) })
            s.lathe([(0.262, 0), (0.290, 0.035), (0.262, 0.11), (0.17, 0.19), (0.05, 0.225)], 0, 0.385, 0, c.main.shade(-0.18), seg: 26)
            for r in 0..<4 { let y: Float = 0.425 + Float(r) * 0.045, rr: Float = [0.283, 0.264, 0.215, 0.145][r], n = [18, 16, 13, 9][r]; for i in 0..<n { let a = (Float(i) + (r % 2 == 0 ? 0 : 0.5)) / Float(n) * 2 * .pi; s.ball(0.032, cos(a) * rr, y, sin(a) * rr, c.main.shade(r % 2 == 0 ? -0.08 : -0.24), sy: 0.6, seg: 6) } }
            s.rod(V3(0, 0.60, 0), V3(0.05, 0.72, 0), 0.026, c.main.shade(-0.3)); s.at(0.05, 0.70, 0, yaw: 0.5, roll: -0.5) { s.ball(0.085, 0.085, 0, 0, c.leaf, sy: 0.16, sz: 0.55, seg: 10) }
            s.at(0, 0.05, 0.155, pitch: 0.0) { s.box(0.13, 0.15, 0.09, 0, 0, 0, c.cream, bevel: 0); s.disc(0.065, 0.09, 0, 0.15, -0.045, c.cream, seg: 14); s.box(0.10, 0.14, 0.098, 0, 0, 0, c.accent, bevel: 0); s.disc(0.050, 0.098, 0, 0.14, -0.049, c.accent, seg: 14); s.ball(0.008, 0.030, 0.08, 0.052, c.gold, seg: 5) }
            for yaw in [Float(0.85), -0.85, 2.3, 4.0] { s.at(0, 0.27, 0, yaw: yaw) { s.at(0, 0, 0.238) { s.disc(0.050, 0.022, 0, 0, -0.006, c.cream, seg: 16); s.disc(0.036, 0.028, 0, 0, -0.006, c.window, seg: 16); s.box(0.006, 0.072, 0.031, 0, -0.036, 0, c.cream, bevel: 0) } } }
            s.at(0, 0.315, 0.246) { s.sign(0, 0, 0.16, 0.055, c.cream, c.accent, strokes: 3) }
        }
        // 郵筒、信與松鼠
        s.cyl(0.050, 0.17, 0.28, 0.034, 0.10, c.accent, seg: 14); s.ball(0.055, 0.28, 0.205, 0.10, c.accent, sy: 0.6, from: 0.5, to: 1, seg: 14); s.cyl(0.056, 0.012, 0.28, 0.196, 0.10, c.accent.shade(-0.2), seg: 14); s.cyl(0.056, 0.02, 0.28, 0.034, 0.10, c.ink, seg: 14); s.box(0.055, 0.010, 0.012, 0.28, 0.155, 0.147, c.ink, bevel: 0); s.box(0.045, 0.036, 0.010, 0.28, 0.098, 0.147, c.cream, bevel: 0)
        s.at(0.06, 0.034, 0.28, yaw: 0.3) { let fur = IslePaint(0.80, 0.45, 0.22)
            s.ball(0.046, 0, 0.055, 0, fur, sy: 1.2, seg: 11); s.ball(0.030, 0, 0.052, 0.022, c.cream, sy: 1.2, seg: 9); s.ball(0.038, 0, 0.130, 0.010, fur, seg: 11); s.ball(0.018, 0, 0.120, 0.038, c.cream, seg: 8); s.ball(0.006, 0, 0.126, 0.055, c.ink, seg: 5)
            for e in [Float(-1), 1] { s.cone(0.012, 0.002, 0.034, e * 0.022, 0.155, 0.004, fur, seg: 6); s.ball(0.006, e * 0.016, 0.138, 0.043, c.ink, seg: 5); s.rod(V3(e * 0.036, 0.085, 0.01), V3(e * 0.016, 0.070, 0.052), 0.009, fur) }
            s.box(0.055, 0.036, 0.006, 0, 0.058, 0.058, c.white, bevel: 0); s.ball(0.006, 0, 0.076, 0.062, c.accent, seg: 5)
            for (i, p) in [(Float(0.045), Float(-0.045)), (0.095, -0.065), (0.145, -0.060), (0.180, -0.035)].enumerated() { s.ball(0.034 + Float(i % 3) * 0.004, 0, p.0, p.1, fur.shade(0.12), seg: 9) } }
        for (x, z) in [(Float(0.34), Float(0.32)), (0.28, 0.36), (-0.32, 0.30)] { s.ball(0.022, x, 0.055, z, c.second, sy: 1.2, seg: 8); s.ball(0.024, x, 0.070, z, c.main.shade(-0.2), sy: 0.6, seg: 8) }
        s.tree(c, 0.32, 0.034, -0.30, 0.95, IslePaint(0.90, 0.58, 0.28)); ferns(s, c, -0.38, 0.034, 0.10, 0.9); shrooms(s, -0.24, 0.034, 0.34, 0.9, c.accent)
    }

    private static func mossBridge(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass)
        s.box(0.52, 0.010, 0.92, 0, 0.032, 0, c.accent.finished(.gloss), bevel: 0)
        for i in 0..<6 { s.box(0.012, 0.004, 0.10, -0.16 + Float(i % 3) * 0.16, 0.042, -0.36 + Float(i) * 0.145, c.white, bevel: 0) }
        for i in 0..<12 { let side: Float = i % 2 == 0 ? -1 : 1, z: Float = -0.42 + Float(i / 2) * 0.165; if abs(z) > 0.17 { s.ball(0.050, side * 0.28, 0.045, z, c.main.shade(Float(i % 3) * 0.08 - 0.08), sy: 0.7, seg: 8) } }
        // 石拱橋：沿 x 跨過溪
        let n = 12, half: Float = 0.15
        func deck(_ t: Float) -> Float { 0.06 + 0.26 * sin(t * .pi) }
        func under(_ t: Float) -> Float { let u = (t - 0.5) * 2 / 0.60; return abs(u) >= 1 ? 0.03 : 0.03 + 0.20 * (1 - u * u).squareRoot() }
        for i in 0..<n {
            let t0 = Float(i) / Float(n), t1 = Float(i + 1) / Float(n), x0 = -0.62 + 1.24 * t0, x1 = -0.62 + 1.24 * t1, y0 = deck(t0), y1 = deck(t1), u0 = min(under(t0), y0 - 0.03), u1 = min(under(t1), y1 - 0.03), tone = c.main.shade((IsleScenery.noise(i, 3) - 0.5) * 0.18)
            s.polygon([V3(x0, y0, half), V3(x1, y1, half), V3(x1, y1, -half), V3(x0, y0, -half)], tone.shade(0.12))
            s.polygon([V3(x0, u0, half), V3(x1, u1, half), V3(x1, y1, half), V3(x0, y0, half)], tone); s.polygon([V3(x1, u1, -half), V3(x0, u0, -half), V3(x0, y0, -half), V3(x1, y1, -half)], tone)
            s.polygon([V3(x0, u0, -half), V3(x1, u1, -half), V3(x1, u1, half), V3(x0, u0, half)], tone.shade(-0.2))
            let yaw = atan2(y1 - y0, x1 - x0), len = ((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)).squareRoot()
            for side in [Float(-1), 1] { s.at((x0 + x1) / 2, (y0 + y1) / 2, side * (half - 0.020), roll: yaw) { s.box(len * 0.94, 0.060, 0.050, 0, -0.004, 0, c.main.shade((IsleScenery.noise(i, side > 0 ? 7 : 9) - 0.5) * 0.24), bevel: 0.012); if (i + (side > 0 ? 0 : 1)) % 3 != 0 { s.ball(0.050, 0, 0.056, 0, c.second.shade(Float(i % 2) * 0.12 - 0.06), sy: 0.35, sz: 0.55, seg: 8) } } }
        }
        for (x, z, k) in [(Float(-0.72), Float(-0.30), Float(1.25)), (0.69, -0.28, 0.95), (-0.44, -0.36, 0.7)] { s.tree(c, x, 0.034, z, k, c.second) }
        for side in [Float(-1), 1] { for i in 0..<3 { s.cyl(0.052, 0.007, side * (0.70 + Float(i) * 0.085), 0.034, Float(i % 2) * 0.05, c.stone, seg: 8) } }
        // 石燈與小狐狸
        s.box(0.10, 0.03, 0.10, -0.66, 0.034, 0.30, c.main, bevel: 0.006); s.cyl(0.026, 0.11, -0.66, 0.06, 0.30, c.main, seg: 8); s.box(0.085, 0.060, 0.085, -0.66, 0.168, 0.30, c.paper, bevel: 0.004); for (dx, dz) in [(Float(-0.038), Float(-0.038)), (0.038, -0.038), (-0.038, 0.038), (0.038, 0.038)] { s.box(0.014, 0.062, 0.014, -0.66 + dx, 0.168, 0.30 + dz, c.main, bevel: 0) }; s.hip(0.14, 0.05, 0.14, -0.66, 0.228, 0.30, c.main.shade(-0.06), topW: 0.2, topD: 0.2); s.ball(0.045, -0.66, 0.272, 0.30, c.second, sy: 0.4, seg: 8)
        s.at(0.66, 0.034, 0.28, yaw: 0.5) { let fox = IslePaint(0.93, 0.52, 0.22); s.ball(0.045, 0, 0.055, 0, fox, sy: 1.2, seg: 10); s.ball(0.026, 0, 0.055, 0.026, c.white, sy: 1.2, seg: 8); s.ball(0.038, 0, 0.130, 0.01, fox, seg: 10); s.cone(0.020, 0.005, 0.05, 0, 0.118, 0.03, fox, seg: 6); s.ball(0.007, 0, 0.122, 0.050, c.ink, seg: 5); for e in [Float(-1), 1] { s.cone(0.016, 0.002, 0.045, e * 0.022, 0.152, 0, fox, seg: 5); s.ball(0.005, e * 0.016, 0.136, 0.044, c.ink, seg: 4) }; s.ball(0.036, 0.055, 0.045, -0.035, fox, sx: 1.5, seg: 9); s.ball(0.020, 0.105, 0.050, -0.030, c.white, seg: 7) }
        ferns(s, c, -0.84, 0.034, 0.16, 1.0); ferns(s, c, 0.84, 0.034, 0.30, 1.0); shrooms(s, -0.40, 0.034, 0.36, 1.0, c.vermilion)
    }

    private static func owlHollow(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let bark = c.main
        s.lathe([(0.24, 0), (0.18, 0.06), (0.150, 0.20), (0.150, 0.44), (0.165, 0.60), (0.145, 0.70)], -0.02, 0.032, -0.08, bark, seg: 18, bands: (0..<18).map { bark.shade($0 % 2 == 0 ? 0.05 : -0.07) })
        for i in 0..<5 { let a = Float(i) * 1.2566 + 0.5; s.rod(V3(-0.02 + cos(a) * 0.14, 0.10, -0.08 + sin(a) * 0.14), V3(-0.02 + cos(a) * 0.29, 0.040, -0.08 + sin(a) * 0.29), 0.036, bark.shade(-0.05)) }
        for (b, e, r) in [(V3(0.06, 0.54, -0.06), V3(0.30, 0.68, 0.0), Float(0.040)), (V3(-0.10, 0.56, -0.06), V3(-0.30, 0.72, -0.06), 0.038), (V3(-0.02, 0.62, -0.14), V3(0.0, 0.82, -0.28), 0.038)] { s.rod(b, e, r, bark) }
        for (i, p) in [(Float(-0.02), Float(0.90), Float(-0.10), Float(0.25)), (0.24, 0.78, -0.02, 0.17), (-0.25, 0.80, -0.06, 0.17), (0.02, 0.80, -0.27, 0.17), (0.02, 0.84, 0.10, 0.15), (-0.06, 1.08, -0.08, 0.16)].enumerated() { s.ball(p.3, p.0, p.1, p.2, c.second.shade(Float(i % 3) * 0.08 - 0.06), sy: 0.84, seg: 13) }
        // 樹洞裡的貓頭鷹
        s.at(-0.02, 0.44, 0.060) {
            s.ring(0.090, 0.022, 0, 0, 0.018, bark.shade(0.2), seg: 20); s.disc(0.088, 0.012, 0, 0, 0.005, c.ink, seg: 20)
            s.ball(0.062, 0, -0.020, 0.030, IslePaint(0.66, 0.50, 0.36), sy: 1.2, seg: 12); s.ball(0.040, 0, -0.040, 0.056, c.cream, sy: 1.1, seg: 10)
            for e in [Float(-1), 1] { s.disc(0.028, 0.010, e * 0.026, 0.012, 0.078, c.cream, seg: 14); s.disc(0.019, 0.014, e * 0.026, 0.012, 0.078, c.lit(c.accent, day: 0.3), seg: 12); s.disc(0.010, 0.018, e * 0.026, 0.012, 0.078, c.ink, seg: 9); s.cone(0.014, 0.002, 0.036, e * 0.036, 0.040, 0.034, IslePaint(0.56, 0.40, 0.28), seg: 5) }
            s.at(0, -0.006, 0.084, pitch: 2.5) { s.cone(0.009, 0.001, 0.024, 0, 0, 0, c.gold, seg: 5) }
        }
        // 小門、樹梯、掛燈
        s.at(-0.02, 0.034, 0.115) { s.box(0.11, 0.12, 0.05, 0, 0, 0, c.cream, bevel: 0); s.disc(0.055, 0.05, 0, 0.12, -0.025, c.cream, seg: 14); s.box(0.086, 0.115, 0.058, 0, 0, 0, c.accent.shade(-0.35), bevel: 0); s.disc(0.043, 0.058, 0, 0.115, -0.029, c.accent.shade(-0.35), seg: 14); s.ball(0.007, 0.026, 0.07, 0.032, c.gold, seg: 5) }
        for i in 0..<6 { let a: Float = 0.55 - Float(i) * 0.34, y: Float = 0.10 + Float(i) * 0.075; s.at(-0.02, y, -0.08, yaw: a + .pi / 3) { s.box(0.10, 0.016, 0.085, 0, 0, 0.180, c.wood.shade(0.2), bevel: 0.003) } }
        s.rod(V3(0.27, 0.66, 0.0), V3(0.27, 0.52, 0.0), 0.003, c.iron, seg: 4); s.box(0.05, 0.065, 0.05, 0.27, 0.455, 0.0, c.bulb, bevel: 0.006); s.hip(0.065, 0.022, 0.065, 0.27, 0.52, 0.0, c.iron, topW: 0.2, topD: 0.2)
        for i in 0..<4 { s.box(0.075, 0.022, 0.055, 0.28, 0.034 + Float(i) * 0.022, 0.28, [c.vermilion, c.accent, IslePaint(0.34, 0.56, 0.80), c.second][i], bevel: 0.003) }; s.cyl(0.010, 0.05, 0.28, 0.122, 0.28, c.white, seg: 7); s.ball(0.010, 0.28, 0.182, 0.28, c.bulb, sy: 1.6, seg: 6)
        ferns(s, c, -0.34, 0.034, 0.30, 1.0); shrooms(s, 0.34, 0.034, 0.10, 0.9, c.vermilion); s.ball(0.07, 0.36, 0.045, -0.34, c.stone, sy: 0.7, seg: 8); ferns(s, c, -0.36, 0.034, -0.34, 1.0)
    }

    private static func deer(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ k: Float, _ yaw: Float, grazing: Bool, antlers: Bool) {
        s.at(x, 0.034, z, yaw: yaw) { let coat = c.main
            s.ball(0.070 * k, 0, 0.215 * k, 0, coat, sx: 1.75, seg: 14); s.ball(0.056 * k, 0, 0.195 * k, 0, c.accent, sx: 1.7, sy: 0.8, seg: 12)
            for i in 0..<8 { s.ball(0.010 * k, (-0.08 + Float(i % 4) * 0.050) * k, (0.262 + Float(i / 4) * 0.012) * k, (i < 4 ? 0.040 : -0.034) * k, c.accent, sy: 0.6, seg: 5) }
            for (i, p) in [(Float(-0.085), Float(-0.030)), (-0.085, 0.030), (0.085, -0.030), (0.085, 0.030)].enumerated() { s.rod(V3(p.0 * k, 0.19 * k, p.1 * k), V3((p.0 + (i % 2 == 0 ? 0.016 : -0.010)) * k, 0.10 * k, p.1 * k), 0.017 * k, coat); s.rod(V3((p.0 + (i % 2 == 0 ? 0.016 : -0.010)) * k, 0.10 * k, p.1 * k), V3(p.0 * k, 0.006, p.1 * k), 0.010 * k, coat.shade(-0.1)); s.cyl(0.013 * k, 0.014 * k, p.0 * k, 0, p.1 * k, c.ink, seg: 6) }
            s.ball(0.020 * k, -0.128 * k, 0.235 * k, 0, c.accent, sy: 1.3, seg: 7)
            let base = V3(0.095 * k, 0.235 * k, 0), head = grazing ? V3(0.215 * k, 0.075 * k, 0) : V3(0.165 * k, 0.385 * k, 0)
            s.rod(base, head, 0.030 * k, coat, seg: 9); s.ball(0.034 * k, base.x, base.y, 0, coat, seg: 9); s.ball(0.036 * k, head.x, head.y, 0, coat, seg: 10)
            let nose = grazing ? head + V3(0.030 * k, -0.040 * k, 0) : head + V3(0.055 * k, -0.018 * k, 0)
            s.rod(head, nose, 0.022 * k, coat, seg: 8); s.ball(0.016 * k, nose.x, nose.y, 0, c.accent, seg: 7); s.ball(0.008 * k, nose.x + 0.014 * k, nose.y + 0.004 * k, 0, c.ink, seg: 5)
            for e in [Float(-1), 1] { s.ball(0.006 * k, head.x + 0.020 * k, head.y + 0.010 * k, e * 0.030 * k, c.ink, seg: 5); s.at(head.x - 0.012 * k, head.y + 0.022 * k, e * 0.028 * k, pitch: e * 0.9) { s.ball(0.014 * k, 0, 0.022 * k, 0, coat.shade(0.1), sy: 1.9, sz: 0.5, seg: 7) }
                if antlers { let a = head + V3(-0.004 * k, 0.030 * k, e * 0.014 * k), b = a + V3(-0.020 * k, 0.075 * k, e * 0.045 * k), d = b + V3(0.030 * k, 0.065 * k, e * 0.020 * k); s.rod(a, b, 0.007 * k, c.cream.shade(-0.15)); s.rod(b, d, 0.006 * k, c.cream.shade(-0.15)); s.rod(b, b + V3(-0.045 * k, 0.050 * k, e * 0.015 * k), 0.005 * k, c.cream.shade(-0.15)); s.rod(a + (b - a) * 0.5, a + (b - a) * 0.5 + V3(0.040 * k, 0.030 * k, e * 0.006 * k), 0.005 * k, c.cream.shade(-0.15)) } }
        }
    }

    private static func deerGlade(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.second)
        s.plate([(0.18, 0.05), (0.50, -0.02), (0.84, 0.08), (0.88, 0.30), (0.60, 0.42), (0.24, 0.38)], 0.030, 0.008, c.water)
        for (x, z, r) in [(Float(0.16), Float(0.22), Float(0.045)), (0.36, 0.01, 0.05), (0.90, 0.20, 0.04), (0.42, 0.42, 0.045), (0.74, 0.40, 0.04)] { s.ball(r, x, 0.042, z, c.stone.shade(x * 0.1 - 0.05), sy: 0.65, seg: 8) }
        s.ring(0.05, 0.003, 0.34, 0.040, 0.20, c.white, flat: true, seg: 16); s.ring(0.085, 0.003, 0.34, 0.040, 0.20, c.white, flat: true, seg: 18)
        deer(s, c, -0.34, 0.08, 1.20, -0.35, grazing: false, antlers: true); deer(s, c, 0.08, 0.20, 0.80, -0.1, grazing: true, antlers: false); deer(s, c, -0.66, 0.28, 0.66, 0.5, grazing: false, antlers: false)
        for (x, z, k, t) in [(Float(-0.74), Float(-0.26), Float(1.45), Float(0)), (-0.32, -0.34, 1.1, 0.12), (0.20, -0.30, 1.3, -0.06), (0.69, -0.28, 1.45, 0.06)] { s.tree(c, x, 0.034, z, k, IslePaint(0.40, 0.66, 0.40).shade(t)) }
        ferns(s, c, -0.06, 0.034, -0.30, 1.1); ferns(s, c, 0.48, 0.034, -0.34, 1.1); ferns(s, c, -0.88, 0.034, 0.02, 0.8); shrooms(s, -0.54, 0.034, -0.16, 1.1, c.vermilion)
        for (x, z, p) in [(Float(-0.10), Float(0.38), c.pink), (-0.44, 0.36, c.white), (-0.84, 0.36, c.pink), (0.54, -0.12, c.white)] { IsleScenery.flowers(s, x, 0.034, z, p) }
        for (x, y, z) in [(Float(-0.06), Float(0.10), Float(0.34)), (-0.50, 0.11, 0.38)] { s.cyl(0.002, y - 0.03, x, 0.034, z, c.leaf, seg: 3); for e in [Float(-1), 1] { s.at(x, y, z, roll: e * 0.5) { s.ball(0.016, e * 0.014, 0.004, 0, c.gold.finished(.matte), sy: 0.2, seg: 6) } } }
    }

    private static func canopyWalk(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.grass)
        let trees: [(Float, Float, Float)] = [(-1.06, -0.04, 0.86), (0.02, -0.08, 0.74), (1.06, -0.02, 0.92)], bark = c.main.shade(-0.1)
        for (k, t) in trees.enumerated() {
            s.cone(0.115, 0.070, t.2 + 0.36, t.0, 0.032, t.1, bark, seg: 12)
            for i in 0..<4 { let a = Float(i) * 1.57 + Float(k); s.rod(V3(t.0 + cos(a) * 0.08, 0.09, t.1 + sin(a) * 0.08), V3(t.0 + cos(a) * 0.20, 0.038, t.1 + sin(a) * 0.20), 0.028, bark) }
            for i in 0..<6 { let a = Float(i) * 1.047 + Float(k) * 0.4, r: Float = i % 2 == 0 ? 0.19 : 0.14; s.ball(0.185 - Float(i % 2) * 0.02, t.0 + cos(a) * r, t.2 + 0.40 + Float(i % 3) * 0.045, t.1 + sin(a) * r, c.second.shade(Float((i + k) % 3) * 0.08 - 0.06), sy: 0.80, seg: 12) }
            s.ball(0.20, t.0, t.2 + 0.60, t.1, c.second.shade(0.10), sy: 0.85, seg: 13)
            // 平台
            let y = t.2 - 0.34
            s.cyl(0.285, 0.026, t.0, y, t.1, c.wood.shade(0.25), seg: 10); s.ring(0.28, 0.010, t.0, y + 0.014, t.1, c.wood, flat: true, seg: 20)
            for i in 0..<5 { let a = Float(i) * 1.2566; s.rod(V3(t.0 + cos(a) * 0.23, y, t.1 + sin(a) * 0.23), V3(t.0 + cos(a) * 0.09, y - 0.17, t.1 + sin(a) * 0.09), 0.012, c.wood) }
            for i in 0..<14 { let a = Float(i) / 14 * 2 * .pi, gap = abs(sin(a)) < 0.32 && ((cos(a) > 0 && k < 2) || (cos(a) < 0 && k > 0)); if gap { continue }; s.cyl(0.006, 0.095, t.0 + cos(a) * 0.268, y + 0.024, t.1 + sin(a) * 0.268, c.wood, seg: 4); let b = Float(i + 1) / 14 * 2 * .pi, gapB = abs(sin(b)) < 0.32 && ((cos(b) > 0 && k < 2) || (cos(b) < 0 && k > 0)); if !gapB { s.rod(V3(t.0 + cos(a) * 0.268, y + 0.118, t.1 + sin(a) * 0.268), V3(t.0 + cos(b) * 0.268, y + 0.118, t.1 + sin(b) * 0.268), 0.006, c.wood, seg: 4) } }
        }
        // 吊橋
        for k in 0..<2 {
            let a = trees[k], b = trees[k + 1], p = V3(a.0 + 0.27, a.2 - 0.32, a.1), q = V3(b.0 - 0.27, b.2 - 0.32, b.1), n = 12
            func at(_ i: Int) -> V3 { let t = Float(i) / Float(n); return p + (q - p) * t - V3(0, sin(t * .pi) * 0.085, 0) }
            for i in 0..<n { let m = (at(i) + at(i + 1)) * 0.5; s.box(0.036, 0.010, 0.15, m.x, m.y - 0.008, m.z, c.wood.shade(Float(i % 2) * 0.14 + 0.1), bevel: 0); for side in [Float(-0.075), 0.075] { let o = V3(0, 0, side), h = V3(0, 0.10, 0); s.rod(at(i) + o + h, at(i + 1) + o + h, 0.005, c.cream.shade(-0.2), seg: 4); s.rod(at(i) + o, at(i + 1) + o, 0.005, c.cream.shade(-0.2), seg: 4); if i % 2 == 0 { s.rod(at(i) + o, at(i) + o + h, 0.0035, c.cream.shade(-0.2), seg: 3) } } }
        }
        // 螺旋梯與小木屋
        for i in 0..<11 { let a: Float = 2.6 - Float(i) * 0.34, y: Float = 0.055 + Float(i) * 0.046; s.at(trees[0].0, y, trees[0].1, yaw: a) { s.box(0.085, 0.014, 0.13, 0, 0, 0.150, c.wood.shade(0.2), bevel: 0) } }
        let hut = s.block(0.20, 0.17, 0.17, 1.06, 0.606, 0.155, c.accent); s.face(hut) { s.door(c, -0.035, 0.065, 0.11, c.wood, step: false); s.window(c, 0.055, 0.06, 0.05, 0.05) }; s.windows(hut, c, cols: 1, w: 0.06, h: 0.06, base: 0.06, sides: [.right, .left]); s.gableRoof(hut, 0.085, c.vermilion.shade(-0.1), wall: c.accent, over: 0.03, ribs: 5)
        for x in [Float(0.98), 1.14] { s.rod(V3(x, 0.606, 0.225), V3(1.06 + (x - 1.06) * 0.6, 0.38, 0.07), 0.011, c.wood) }
        for i in 0..<7 { s.ball(0.014, -0.78 + Float(i) * 0.10, 0.604 - Float(i) * 0.0086, 0.075, c.bulb, seg: 6) }
        s.rod(V3(-0.80, 0.615, 0.075), V3(-0.16, 0.56, 0.075), 0.002, c.ink, seg: 3)
        ferns(s, c, -0.60, 0.034, 0.24, 1.3); ferns(s, c, 0.52, 0.034, 0.26, 1.2); ferns(s, c, 0.48, 0.034, -0.30, 1.2); ferns(s, c, -0.52, 0.034, -0.32, 1.2); shrooms(s, 0.16, 0.034, 0.32, 1.3, c.vermilion); shrooms(s, -1.32, 0.034, 0.32, 1.1, c.vermilion)
        deer(s, c, -0.28, 0.24, 0.72, 0.3, grazing: true, antlers: false)
        s.ball(0.075, 0.76, 0.045, 0.34, c.stone, sy: 0.7, seg: 8); s.ball(0.055, 1.34, 0.045, -0.36, c.stone, sy: 0.7, seg: 8)
    }

    private static func spiritTree(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(6)
        s.pad(.square, c.grass)
        let bark = c.main
        // 靈泉
        s.plate([(-0.20, 0.34), (0.16, 0.26), (0.56, 0.34), (0.74, 0.58), (0.56, 0.84), (0.10, 0.90), (-0.28, 0.80), (-0.40, 0.54)], 0.030, 0.008, c.lit(c.accent.shade(-0.25), day: 0.12).finished(.gloss))
        for (x, z, r) in [(Float(-0.28), Float(0.36), Float(0.06)), (-0.44, 0.62, 0.07), (-0.24, 0.86, 0.06), (0.14, 0.93, 0.05), (0.56, 0.90, 0.05), (0.80, 0.58, 0.07), (0.64, 0.34, 0.05)] { s.ball(r, x, 0.045, z, c.stone.shade(x * 0.14), sy: 0.65, seg: 8); if r > 0.055 { s.ball(r * 0.8, x, 0.045 + r * 0.45, z, c.leaf, sy: 0.35, seg: 8) } }
        for i in 0..<4 { s.cyl(0.055, 0.020, -0.08 + Float(i) * 0.13, 0.034, 0.56 + Float(i % 2) * 0.07, c.stone, seg: 9) }
        // 樹幹
        s.lathe([(0.44, 0), (0.33, 0.08), (0.255, 0.24), (0.225, 0.48), (0.245, 0.70), (0.28, 0.82)], -0.06, 0.030, -0.24, bark, seg: 24, bands: (0..<24).map { bark.shade(IsleScenery.noise($0, 2) * 0.20 - 0.12) })
        for i in 0..<9 { let a = Float(i) * 0.70 + 0.3, r: Float = 0.52 + Float(i % 3) * 0.05; let p = V3(-0.06 + cos(a) * 0.24, 0.22, -0.24 + sin(a) * 0.24), m = V3(-0.06 + cos(a) * 0.38, 0.08, -0.24 + sin(a) * 0.38), q = V3(-0.06 + cos(a + 0.2) * r, 0.036, -0.24 + sin(a + 0.2) * r); s.rod(p, m, 0.058, bark.shade(Float(i % 2) * 0.08 - 0.06), seg: 8); s.ball(0.056, m.x, m.y, m.z, bark.shade(Float(i % 2) * 0.08 - 0.06), seg: 8); s.rod(m, q, 0.040, bark.shade(Float(i % 2) * 0.08 - 0.06), seg: 7) }
        for (i, d) in [V3(0.46, 1.06, -0.08), V3(-0.54, 1.02, -0.06), V3(0.10, 1.12, -0.62), V3(-0.10, 1.08, 0.20), V3(0.36, 1.20, -0.48), V3(-0.42, 1.18, -0.50)].enumerated() { s.rod(V3(-0.06, 0.70, -0.24), d, 0.075 - Float(i) * 0.005, bark.shade(Float(i % 2) * 0.06 - 0.04), seg: 8) }
        let crown: [(Float, Float, Float, Float)] = [(-0.06, 1.34, -0.24, 0.40), (0.44, 1.18, -0.10, 0.27), (-0.52, 1.14, -0.08, 0.27), (0.10, 1.20, -0.60, 0.26), (-0.10, 1.16, 0.18, 0.26), (0.36, 1.30, -0.48, 0.25), (-0.42, 1.30, -0.48, 0.26), (0.22, 1.38, 0.0, 0.24), (-0.30, 1.38, 0.0, 0.23), (-0.04, 1.60, -0.24, 0.27)]
        for (i, p) in crown.enumerated() { s.ball(p.3, p.0, p.1, p.2, c.second.shade(Float(i % 4) * 0.06 - 0.10 + p.1 * 0.04), sy: 0.80, seg: 15) }
        // 注連繩與紙垂
        for i in 0..<20 { let a = Float(i) / 20 * 2 * .pi, r: Float = 0.250; s.ball(0.034, -0.06 + cos(a) * r, 0.46 + Float(i % 2) * 0.008, -0.24 + sin(a) * r, IslePaint(0.94, 0.86, 0.62).shade(Float(i % 2) * 0.1 - 0.05), seg: 8) }
        for i in 0..<7 { s.at(-0.06, 0.44, -0.24, yaw: Float(i) / 7 * 2 * .pi + 0.2) { for k in 0..<3 { s.box(0.036, 0.040, 0.006, Float(k % 2) * 0.020 - 0.010, -0.036 - Float(k) * 0.036, 0.282 - Float(k) * 0.000, c.white, bevel: 0) } } }
        // 小祠、燈籠、木靈
        s.box(0.24, 0.05, 0.22, -0.62, 0.034, 0.34, c.stone, bevel: 0.008); let shrine = s.block(0.15, 0.13, 0.13, -0.62, 0.084, 0.33, c.wood.shade(0.15)); s.face(shrine) { s.slidingDoor(c, 0, 0.09, 0.09, frame: c.darkWood) }; s.gableRoof(shrine, 0.09, c.slate, wall: c.wood.shade(0.15), over: 0.045, ribs: 5)
        for (x, z) in [(Float(-0.80), Float(0.62)), (0.80, 0.16), (-0.82, 0.06)] { s.cyl(0.028, 0.13, x, 0.034, z, c.stone, seg: 7); s.box(0.080, 0.055, 0.080, x, 0.160, z, c.paper, bevel: 0.004); s.hip(0.13, 0.045, 0.13, x, 0.214, z, c.stone.shade(-0.06), topW: 0.15, topD: 0.15) }
        func kodama(_ x: Float, _ y: Float, _ z: Float, _ k: Float, _ tilt: Float) { s.at(x, y, z, yaw: 0.4, roll: tilt) { s.cone(0.020 * k, 0.014 * k, 0.050 * k, 0, 0, 0, c.white, seg: 8); s.ball(0.034 * k, 0, 0.072 * k, 0, c.white.glowing(0.15), seg: 11); for e in [Float(-1), 1] { s.ball(0.007 * k, e * 0.013 * k, 0.078 * k, 0.029 * k, c.ink, seg: 5) }; s.ball(0.005 * k, 0.002, 0.060 * k, 0.031 * k, c.ink, seg: 5) } }
        kodama(0.34, 0.085, 0.14, 1.2, 0.2); kodama(0.46, 0.034, 0.20, 1.0, -0.2); kodama(-0.34, 0.034, 0.14, 1.0, 0.1); kodama(0.31, 0.054, 0.56 + 0.07, 0.9, 0); kodama(-0.72, 0.034, -0.44, 1.0, -0.15)
        s.moving(.bob(height: 0.05), 0, 0.5, 0.2) { for i in 0..<14 { let a = Float(i) * 2.1; s.ball(0.014, cos(a) * (0.30 + Float(i) * 0.030), Float((i * 5) % 8) * 0.06 - 0.28, sin(a) * (0.22 + Float(i) * 0.024), c.accent.glowing(0.85), seg: 6) } }
        ferns(s, c, 0.80, 0.034, -0.72, 1.4); ferns(s, c, -0.80, 0.034, -0.80, 1.4); ferns(s, c, 0.84, 0.034, 0.84, 1.0); shrooms(s, -0.84, 0.034, 0.86, 1.3, c.vermilion); shrooms(s, 0.56, 0.034, -0.78, 1.3, IslePaint(0.90, 0.66, 0.38))
    }
}
