import Foundation

/// 蔚藍假期：白牆、藍頂與下午四點的光。
extension IsleSeriesArt {
    static let aegean: [IsleSeriesArt] = [
        IsleSeriesArt(.aegean, "white_cottage", "白牆小屋", .ed1Common, .single, "#FBFAF5", "#2F74C0", "#E85D9E", "牆一年刷一次，心事也是", whiteCottage),
        IsleSeriesArt(.aegean, "olive_terrace", "橄欖樹露台", .ed1Common, .single, "#F4EEDF", "#7D9B5A", "#C9853F", "一棵樹可以活一千年，它不趕時間", oliveTerrace),
        IsleSeriesArt(.aegean, "lemon_stand", "檸檬冰攤", .ed1Common, .single, "#FFE066", "#FBFAF5", "#3E8ED0", "酸一下，就醒了", lemonStand),
        IsleSeriesArt(.aegean, "blue_steps", "藍色階梯巷", .ed1Common, .duo, "#FBFAF5", "#3E8ED0", "#E85D9E", "每一階都畫著海，走上去就是天", blueSteps),
        IsleSeriesArt(.aegean, "amphora_garden", "陶甕庭園", .ed1Common, .single, "#D08A54", "#FBFAF5", "#9A7BC8", "裝過酒、裝過油，現在裝著花", amphoraGarden),
        IsleSeriesArt(.aegean, "infinity_pool", "無邊際泳池", .ed2Craft, .square, "#FBFAF5", "#3FB8D9", "#F2C879", "水的盡頭接著天，視線終於可以走遠", infinityPool),
        IsleSeriesArt(.aegean, "seaside_taverna", "海岸小酒館", .ed2Craft, .duo, "#FBFAF5", "#3E8ED0", "#F2A541", "老闆只問你餓不餓，不問你幾點走", taverna),
        IsleSeriesArt(.aegean, "bell_gate", "三鐘之門", .ed2Craft, .single, "#FBFAF5", "#2F74C0", "#E9B949", "風搖鐘，鐘搖午後", bellGate),
        IsleSeriesArt(.aegean, "marble_ruins", "白石神殿", .ed3Landmark, .block, "#F4EEDF", "#D8CDB6", "#7D9B5A", "屋頂早就不見了，柱子還記得天空", marbleRuins),
        IsleSeriesArt(.aegean, "open_theater", "半圓劇場", .ed3Landmark, .square, "#EFE4CE", "#C9B48A", "#C8433A", "站在中央輕聲說話，最後一排也聽得見", openTheater),
        IsleSeriesArt(.aegean, "azure_dome", "藍頂聖堂", .ed4Wonder, .corner, "#FDFCF8", "#1F6FC4", "#E9B949", "整座島最藍的地方，連海都來借顏色", azureDome),
    ]

    /// 九重葛：沿著牆一路開。
    private static func blossom(_ s: IsleSculptor, _ c: IslePalette, _ points: [(Float, Float)], _ r: Float = 0.045) {
        for (i, p) in points.enumerated() {
            s.ball(r, p.0, p.1, 0.006, i % 3 == 0 ? c.leaf : c.accent.shade(Float(i % 2) * 0.16), sz: 0.55, seg: 8)
            s.ball(r * 0.6, p.0 + r * 0.7, p.1 - r * 0.4, 0.012, c.accent.shade(0.08), sz: 0.6, seg: 7)
        }
    }

    private static func whiteCottage(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.25))
        let b = s.block(0.58, 0.34, 0.50, -0.06, 0.035, -0.14, c.main, bevel: 0.022)
        let up = s.block(0.32, 0.26, 0.34, -0.17, b.top, -0.20, c.main, bevel: 0.022)
        s.face(b) { s.door(c, 0.10, 0.13, 0.19, c.second, arch: true); s.window(c, -0.14, 0.12, 0.10, 0.11, .plain, frame: c.second); blossom(s, c, [(0.25, 0.08), (0.255, 0.16), (0.24, 0.24), (0.20, 0.31), (0.12, 0.33)]) }
        s.windows(b, c, cols: 2, w: 0.10, h: 0.11, base: 0.12, .plain, sides: [.right, .back, .left], frame: c.second)
        s.windows(up, c, cols: 1, w: 0.10, h: 0.12, base: 0.08, .arch, frame: c.second)
        s.parapet(b, c.main, floor: c.stone.shade(0.2), h: 0.04, over: 0.002)
        s.ball(0.155, up.x, up.top - 0.01, up.z, c.second.finished(.gloss), sy: 0.85, from: 0.5, to: 1, seg: 20)
        s.ball(0.020, up.x, up.top + 0.128, up.z, c.main, seg: 7)
        s.steps(0.30, -0.02, 0.10, 0.30, 5, c.main.shade(-0.04), run: 0.058, y: 0.035)
        s.table(c, 0.13, b.top + 0.014, -0.17, c.second)
        s.pot(c, -0.34, 0.035, 0.24, 1.5, c.accent)
        s.pot(c, -0.22, 0.035, 0.30, 1.2, c.accent.shade(0.2))
        for i in 0..<5 { s.box(0.10, 0.004, 0.07, 0.04 + Float(i % 2) * 0.02, 0.035, 0.17 + Float(i) * 0.055, c.stone, bevel: 0) }
    }

    private static func oliveTerrace(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.main)
        s.box(0.56, 0.11, 0.54, -0.14, 0.035, -0.14, c.main.shade(-0.06), bevel: 0.016)
        s.box(0.48, 0.016, 0.46, -0.14, 0.140, -0.14, c.soil, bevel: 0)
        let trunk = IslePaint(0.52, 0.44, 0.36)
        let twist: [V3] = [V3(-0.14, 0.14, -0.14), V3(-0.08, 0.26, -0.12), V3(-0.16, 0.38, -0.16), V3(-0.12, 0.50, -0.14)]
        for i in 0..<3 { s.rod(twist[i], twist[i + 1], 0.055 - Float(i) * 0.010, trunk.shade(Float(i) * 0.05), seg: 9) }
        s.ball(0.052, twist[1].x, twist[1].y, twist[1].z, trunk, seg: 8)
        s.rod(twist[2], V3(0.06, 0.48, -0.06), 0.022, trunk)
        s.rod(twist[2], V3(-0.32, 0.48, -0.16), 0.020, trunk)
        for (i, p) in [(Float(-0.12), Float(0.60), Float(-0.14), Float(0.19)), (0.08, 0.52, -0.04, 0.14), (-0.32, 0.53, -0.14, 0.13), (-0.10, 0.53, 0.05, 0.13), (-0.14, 0.52, -0.32, 0.12)].enumerated() {
            s.ball(p.3, p.0, p.1, p.2, IslePaint(0.56, 0.66, 0.46).shade(Float(i % 3) * 0.08 - 0.08), sy: 0.72, seg: 12)
        }
        for i in 0..<9 { let a = Float(i) * 2.4; s.ball(0.014, -0.12 + cos(a) * 0.19, 0.50 + Float(i % 3) * 0.05, -0.12 + sin(a) * 0.19, IslePaint(0.34, 0.38, 0.24), sy: 1.3, seg: 6) }
        s.bench(c, 0.28, 0.035, -0.10, yaw: 0, w: 0.22, c.wood.shade(0.2))
        s.table(c, 0.20, 0.035, 0.24, c.white)
        s.cyl(0.010, 0.045, 0.19, 0.115, 0.25, IslePaint(0.30, 0.46, 0.30, finish: .gloss), seg: 7)
        s.lathe([(0.030, 0), (0.062, 0.05), (0.066, 0.10), (0.034, 0.16), (0.040, 0.18)], -0.30, 0.035, 0.28, c.accent, seg: 14)
        for (x, z) in [(Float(-0.10), Float(0.25)), (0.0, 0.34), (-0.14, 0.38)] { s.cyl(0.045, 0.006, x, 0.035, z, c.stone.shade(0.1), seg: 8) }
    }

    private static func lemonStand(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.25))
        let lemon = c.main
        let b = s.block(0.62, 0.24, 0.34, 0, 0.035, -0.02, c.second)
        s.face(b) { for i in 0..<7 { s.box(0.044, 0.235, 0.010, -0.264 + Float(i) * 0.088, 0, 0, i % 2 == 0 ? lemon : c.second, bevel: 0) } }
        for side in [IsleSide.right, .left, .back] { s.face(b, side) { s.box(b.width(side) * 0.9, 0.04, 0.010, 0, 0.17, 0, lemon, bevel: 0) } }
        s.box(0.68, 0.024, 0.40, 0, 0.275, -0.02, c.wood.shade(0.3), bevel: 0.004)
        for x in [Float(-0.30), 0.30] { s.cyl(0.011, 0.38, x, 0.295, -0.16, c.accent, seg: 6); s.cyl(0.011, 0.30, x, 0.295, 0.13, c.accent, seg: 6) }
        s.at(0, 0, -0.20) { s.awning(0, 0.69, 0.70, 0.40, c.accent, c.second, drop: 0.10) }
        s.box(0.70, 0.018, 0.018, 0, 0.675, -0.19, c.accent, bevel: 0)
        // 大檸檬招牌
        s.at(0, 0.785, -0.13, roll: 0.35) {
            s.ball(0.095, 0, 0, 0, lemon, sx: 1.32, seg: 14)
            s.ball(0.024, 0.130, 0, 0, lemon.shade(-0.08), seg: 7)
            s.ball(0.040, -0.10, 0.055, 0, c.leaf, sx: 1.3, sy: 0.3, sz: 0.7, seg: 7)
        }
        s.lathe([(0.050, 0), (0.060, 0.02), (0.060, 0.13), (0.045, 0.15)], -0.17, 0.297, 0.02, c.glass, seg: 14)
        s.cyl(0.052, 0.085, -0.17, 0.300, 0.02, lemon.shade(0.2), seg: 14)
        s.cyl(0.050, 0.012, -0.17, 0.445, 0.02, c.accent, seg: 12)
        for i in 0..<3 { let x = 0.0 + Float(i) * 0.075; s.cone(0.018, 0.024, 0.055, x, 0.298, 0.08, lemon.shade(0.25), seg: 8); s.cyl(0.003, 0.05, x + 0.006, 0.34, 0.08, c.accent, seg: 4) }
        for i in 0..<6 { s.ball(0.023, 0.07 + Float(i % 3) * 0.05, 0.315 + Float(i / 3) * 0.03, -0.08, lemon, sx: 1.2, seg: 7) }
        s.crate(c, -0.30, 0.035, 0.28, lemon)
        s.crate(c, -0.19, 0.035, 0.32, lemon, yaw: 0.3)
        s.pot(c, 0.34, 0.035, 0.26, 2.0)
        for i in 0..<4 { let a = Float(i) * 1.6; s.ball(0.016, 0.34 + cos(a) * 0.058, 0.165, 0.26 + sin(a) * 0.058, lemon, seg: 6) }
    }

    private static func blueSteps(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.25))
        // 階梯往左邊爬高
        for i in 0..<8 {
            let h: Float = 0.055 * Float(8 - i), x: Float = -0.40 + Float(i) * 0.135
            s.box(0.135, h, 0.34, x, 0.035, 0.06, c.main, bevel: 0.004)
            s.at(x + 0.0675, 0.035, 0.06, yaw: .pi / 2) { s.box(0.33, 0.045, 0.006, 0, h - 0.050, 0, i % 2 == 0 ? c.second : c.second.shade(0.35), bevel: 0) }
        }
        let left = s.block(0.46, 0.66, 0.86, -0.69, 0.035, -0.01, c.main, bevel: 0.02)
        s.windows(left, c, cols: 1, rows: 1, w: 0.11, h: 0.13, base: 0.42, .plain, sides: [.front, .back, .left], frame: c.second)
        s.face(left, .right) { s.at(-0.07, 0.44, 0) { s.door(c, 0, 0.13, 0.15, c.second, arch: false, step: false) } }
        s.parapet(left, c.main, floor: c.stone.shade(0.2), h: 0.04, over: 0.002)
        s.ball(0.16, -0.69, left.top, -0.16, c.second.finished(.gloss), from: 0.5, to: 1, seg: 20)
        s.ball(0.020, -0.69, left.top + 0.165, -0.16, c.main, seg: 7)
        let back = s.block(1.00, 0.56, 0.24, 0.10, 0.035, -0.31, c.main, bevel: 0.02)
        s.face(back) { s.window(c, 0.28, 0.20, 0.12, 0.14, .shutters, frame: c.main.shade(-0.1)); s.window(c, -0.02, 0.36, 0.10, 0.12, .plain, frame: c.second); blossom(s, c, [(0.46, 0.10), (0.45, 0.20), (0.44, 0.30), (0.40, 0.40), (0.33, 0.47), (0.24, 0.51), (0.14, 0.53)], 0.05) }
        s.windows(back, c, cols: 3, w: 0.11, h: 0.13, base: 0.26, .plain, sides: [.back, .right], frame: c.second)
        s.parapet(back, c.main, floor: c.stone.shade(0.2), h: 0.035, over: 0.002)
        for i in stride(from: 1, to: 8, by: 2) { s.pot(c, -0.40 + Float(i) * 0.135, 0.035 + 0.055 * Float(8 - i), 0.19, 1.0, c.accent.shade(Float(i % 4) * 0.08)) }
        s.cyl(0.05, 0.10, 0.78, 0.035, 0.26, IslePaint(0.78, 0.45, 0.32), seg: 12)
        s.bush(c, 0.78, 0.12, 0.26, 0.075, flower: c.accent)
        // 躺著的貓
        s.ball(0.035, 0.66, 0.058, -0.02, IslePaint(0.92, 0.62, 0.34), sx: 1.5, sy: 0.75, seg: 9)
        s.ball(0.022, 0.72, 0.072, -0.01, IslePaint(0.92, 0.62, 0.34), seg: 8)
        for k in [Float(-0.010), 0.010] { s.cone(0.007, 0.001, 0.014, 0.722, 0.090, -0.01 + k, IslePaint(0.92, 0.62, 0.34), seg: 4) }
    }

    private static func amphoraGarden(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.second.shade(-0.06))
        func amphora(_ x: Float, _ y: Float, _ z: Float, _ k: Float, _ paint: IslePaint, flower: IslePaint? = nil) {
            s.lathe([(0.045 * k, 0), (0.05 * k, 0.02 * k), (0.115 * k, 0.15 * k), (0.125 * k, 0.24 * k), (0.085 * k, 0.33 * k), (0.045 * k, 0.37 * k), (0.045 * k, 0.43 * k), (0.064 * k, 0.45 * k)], x, y, z, paint, seg: 18)
            s.ring(0.121 * k, 0.006 * k, x, y + 0.20 * k, z, c.second, flat: true, seg: 20)
            s.ring(0.113 * k, 0.005 * k, x, y + 0.28 * k, z, c.ink, flat: true, seg: 20)
            for side in [Float(-1), 1] { s.at(x + side * 0.072 * k, y + 0.365 * k, z) { s.ring(0.042 * k, 0.009 * k, 0, 0, 0, paint.shade(-0.12), seg: 12) } }
            if let flower { for i in 0..<7 { let a = Float(i) * 0.9; s.ball(0.035 * k, x + cos(a) * 0.045 * k, y + 0.48 * k + Float(i % 2) * 0.025 * k, z + sin(a) * 0.045 * k, i % 3 == 0 ? c.leaf : flower.shade(Float(i % 2) * 0.15), seg: 7) } }
        }
        s.cyl(0.20, 0.07, -0.16, 0.035, -0.16, c.second, seg: 18)
        amphora(-0.16, 0.105, -0.16, 1.30, c.main, flower: c.accent)
        amphora(0.24, 0.035, -0.22, 0.95, c.main.shade(-0.14), flower: IslePaint(0.98, 0.70, 0.80))
        amphora(0.16, 0.035, 0.22, 0.72, c.main.shade(0.14), flower: c.gold)
        s.at(-0.24, 0.080, 0.28, yaw: 0.5, roll: 1.32) { s.at(0, -0.12, 0) { amphora(0, 0, 0, 0.58, c.main.shade(-0.06)) } }
        for i in 0..<9 { s.ball(0.022, 0.34 - Float(i % 3) * 0.035, 0.045, 0.32 + Float(i / 3) * 0.030, i % 2 == 0 ? c.accent : c.leaf, seg: 6) }
        for i in 0..<6 { s.ball(0.018, -0.06 + Float(i % 3) * 0.03, 0.043, 0.33 + Float(i / 3) * 0.03, c.stone, sy: 0.6, seg: 6) }
        for (x, z) in [(Float(0.42), Float(0.0)), (-0.42, 0.06)] { s.box(0.05, 0.05, 0.20, x, 0.035, z, c.second, bevel: 0.01) }
    }

    private static func infinityPool(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.main)
        let water = c.second.finished(.gloss)
        s.box(1.18, 0.10, 0.98, 0.34, 0.030, 0.42, c.main.shade(-0.04), bevel: 0.01)
        s.box(1.10, 0.008, 0.90, 0.36, 0.128, 0.44, water, bevel: 0)
        for i in 0..<5 { s.box(0.18, 0.003, 0.012, 0.02 + Float(i % 3) * 0.30, 0.1355, 0.14 + Float(i) * 0.15, water.shade(0.45), bevel: 0) }
        // 水往前方溢出
        s.box(1.10, 0.095, 0.012, 0.36, 0.033, 0.910, water.shade(0.2), bevel: 0)
        // 躺椅平台
        for (i, x) in [Float(-0.60), -0.44].enumerated() {
            s.at(x, 0.035, 0.44 + Float(i) * 0.02) {
                s.box(0.12, 0.05, 0.34, 0, 0, 0, c.wood.shade(0.3), bevel: 0.004)
                s.box(0.11, 0.020, 0.33, 0, 0.050, 0, c.main, bevel: 0.006)
                s.at(0, 0.055, -0.13, pitch: -0.7) { s.box(0.11, 0.15, 0.020, 0, 0, 0, c.main, bevel: 0.006) }
            }
        }
        s.cyl(0.010, 0.46, -0.52, 0.035, 0.24, c.wood, seg: 6)
        s.parasol(-0.52, 0.46, 0.24, 0.27, 0.11, c.main, c.accent, seg: 10)
        // 別墅
        let a = s.block(1.10, 0.36, 0.56, -0.24, 0.035, -0.58, c.main, bevel: 0.02)
        s.face(a) {
            s.box(0.70, 0.26, 0.018, 0.12, 0, 0, c.slate, bevel: 0)
            for i in 0..<4 { s.box(0.155, 0.235, 0.026, -0.138 + Float(i) * 0.172, 0.010, 0, c.window, bevel: 0) }
            s.window(c, -0.40, 0.12, 0.12, 0.14, .arch, frame: IslePaint(0.24, 0.50, 0.78))
        }
        s.windows(a, c, cols: 3, w: 0.13, h: 0.14, base: 0.12, .arch, sides: [.right, .back, .left], frame: IslePaint(0.24, 0.50, 0.78))
        s.parapet(a, c.main, floor: c.accent.shade(0.3), h: 0.04, over: 0.004)
        let b = s.block(0.50, 0.30, 0.46, -0.50, a.top, -0.60, c.main, bevel: 0.02)
        s.windows(b, c, cols: 2, w: 0.11, h: 0.14, base: 0.08, .arch, frame: IslePaint(0.24, 0.50, 0.78))
        s.parapet(b, c.main, floor: c.accent.shade(0.3), h: 0.035, over: 0.004)
        for x in [Float(-0.16), 0.26] { for z in [Float(-0.80), -0.38] { s.box(0.022, 0.26, 0.022, x, a.top, z, c.wood, bevel: 0) } }
        for z in [Float(-0.80), -0.38] { s.box(0.50, 0.020, 0.024, 0.05, a.top + 0.244, z, c.wood, bevel: 0) }
        for i in 0..<7 { s.box(0.018, 0.018, 0.54, -0.18 + Float(i) * 0.076, a.top + 0.26, -0.59, c.wood.shade(0.1), bevel: 0) }
        s.table(c, 0.05, a.top + 0.014, -0.58, c.main)
        IsleScenery.palm(s, 0.60, 0.035, -0.46, 0.92, lean: V3(-0.02, 0, -0.04))
        s.bush(c, 0.50, 0.035, -0.28, 0.07, flower: IslePaint(0.91, 0.36, 0.62))
        s.bush(c, -0.84, 0.035, 0.78, 0.08, flower: IslePaint(0.91, 0.36, 0.62))
    }

    private static func taverna(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.22))
        let b = s.block(0.92, 0.42, 0.50, -0.38, 0.035, -0.17, c.main, bevel: 0.02)
        s.face(b) {
            s.door(c, 0, 0.15, 0.22, c.second, arch: true)
            s.window(c, -0.28, 0.12, 0.15, 0.14, .shutters, frame: c.main.shade(-0.1))
            s.window(c, 0.28, 0.12, 0.15, 0.14, .shutters, frame: c.main.shade(-0.1))
        }
        s.windows(b, c, cols: 3, w: 0.12, h: 0.14, base: 0.13, .plain, sides: [.right, .back, .left], frame: c.second)
        s.gableRoof(b, 0.17, IslePaint(0.86, 0.52, 0.34), wall: c.main, over: 0.05, ribs: 11)
        s.at(-0.38, 0.35, 0.10) { s.sign(0, 0, 0.36, 0.085, c.second, c.main, strokes: 4) }
        // 葡萄棚
        for x in [Float(0.16), 0.86] { for z in [Float(-0.38), 0.36] { s.box(0.028, 0.44, 0.028, x, 0.035, z, c.main.shade(-0.04), bevel: 0.004) } }
        for z in [Float(-0.38), 0.36] { s.box(0.78, 0.022, 0.026, 0.51, 0.475, z, c.wood.shade(0.1), bevel: 0) }
        for i in 0..<8 { s.box(0.018, 0.018, 0.84, 0.16 + Float(i) * 0.10, 0.497, -0.01, c.wood.shade(0.2), bevel: 0) }
        for i in 0..<14 {
            let x: Float = 0.18 + IsleScenery.noise(i, 2) * 0.64, z: Float = -0.38 + IsleScenery.noise(i, 6) * 0.72
            s.ball(0.060, x, 0.520, z, c.leaf.shade(Float(i % 3) * 0.09 - 0.08), sy: 0.45, seg: 8)
            if i % 2 == 0 { s.ball(0.022, x, 0.470, z, IslePaint(0.46, 0.28, 0.58), sy: 1.6, seg: 7) }
        }
        for (x, z) in [(Float(0.36), Float(-0.18)), (0.68, 0.12), (0.34, 0.20)] {
            s.table(c, x, 0.035, z, c.main, r: 0.060)
            s.cyl(0.061, 0.006, x, 0.113, z, c.second, seg: 12)
            s.ball(0.010, x, 0.128, z, c.bulb, seg: 6)
        }
        s.pot(c, -0.58, 0.035, 0.18, 1.5, IslePaint(0.91, 0.36, 0.62))
        s.pot(c, -0.18, 0.035, 0.18, 1.5, IslePaint(0.91, 0.36, 0.62))
        s.barrel(c, -0.78, 0.035, 0.22, 1.2)
        s.bulbs(V3(0.16, 0.46, 0.36), V3(0.86, 0.46, 0.36), 6, [c.bulb], sag: 0.03)
    }

    private static func bellGate(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.25))
        let b = s.block(0.70, 0.40, 0.20, 0, 0.035, -0.12, c.main, bevel: 0.016)
        for side in [IsleSide.front, .back] {
            s.face(b, side) {
                s.disc(0.105, 0.010, 0, 0.20, -0.002, c.second, seg: 18)
                s.box(0.21, 0.20, 0.016, 0, 0, 0, c.second, bevel: 0)
                s.box(0.17, 0.19, 0.022, 0, 0, 0, c.second.shade(-0.25), bevel: 0)
                s.box(0.008, 0.28, 0.026, 0, 0, 0, c.second.shade(0.2), bevel: 0)
                for x in [Float(-0.24), 0.24] { s.window(c, x, 0.12, 0.08, 0.14, .arch, frame: c.second) }
            }
        }
        s.box(0.76, 0.03, 0.25, 0, b.top, -0.12, c.main, bevel: 0.008)
        func bay(_ x: Float, _ y: Float, _ k: Float) {
            s.at(x, y, -0.12) {
                s.archway(0.13 * k, 0.13 * k, 0.045 * k, 0.13, c.main, seg: 8)
                s.box(0.15 * k, 0.012, 0.012, 0, 0.165 * k, 0, c.darkWood, bevel: 0)
                s.lathe([(0.046 * k, 0), (0.040 * k, 0.014 * k), (0.030 * k, 0.050 * k), (0.018 * k, 0.072 * k), (0.004 * k, 0.078 * k)], 0, 0.090 * k, 0, c.accent.finished(.metal), seg: 14)
                s.ball(0.010 * k, 0, 0.088 * k, 0, c.accent.shade(-0.3), seg: 6)
            }
        }
        bay(-0.20, b.top + 0.028, 1)
        bay(0.20, b.top + 0.028, 1)
        s.box(0.60, 0.030, 0.17, 0, b.top + 0.262, -0.12, c.main, bevel: 0.006)
        bay(0, b.top + 0.290, 1)
        s.cyl(0.007, 0.13, 0, b.top + 0.520, -0.12, c.iron, seg: 6)
        s.box(0.07, 0.012, 0.012, 0, b.top + 0.600, -0.12, c.iron, bevel: 0)
        s.steps(0, 0.0, 0.34, 0.06, 2, c.main.shade(-0.05), run: 0.07, y: 0.035)
        s.at(0.30, 0.035, -0.02) { blossom(s, c.tinted(IslePaint(0.91, 0.36, 0.62)), [(0, 0.05), (0.03, 0.13), (0.02, 0.22), (-0.02, 0.30)]) }
        for x in [Float(-0.34), 0.34] { s.pot(c, x, 0.035, 0.24, 1.7, IslePaint(0.91, 0.36, 0.62)) }
        s.cypress(c, -0.38, 0.035, -0.34, 1.0)
        s.cypress(c, 0.38, 0.035, -0.34, 1.0)
    }

    private static func column(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ h: Float, _ paint: IslePaint, capital: Bool = true) {
        s.box(0.15, 0.026, 0.15, x, y, z, paint.shade(-0.06), bevel: 0.006)
        s.cone(0.060, 0.050, h, x, y + 0.026, z, paint, seg: 12)
        for i in 0..<6 { let a = Float(i) / 6 * 2 * .pi; s.rod(V3(x + cos(a) * 0.060, y + 0.03, z + sin(a) * 0.060), V3(x + cos(a) * 0.050, y + h + 0.02, z + sin(a) * 0.050), 0.007, paint.shade(0.18), seg: 4) }
        if capital { s.cone(0.052, 0.076, 0.030, x, y + h + 0.024, z, paint, seg: 12); s.box(0.16, 0.026, 0.16, x, y + h + 0.052, z, paint, bevel: 0.005) }
    }

    private static func marbleRuins(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.grass.shade(0.06))
        for i in 0..<3 { let f = Float(i); s.box(2.44 - f * 0.12, 0.055, 1.50 - f * 0.12, 0, 0.030 + f * 0.055, -0.10, i % 2 == 0 ? c.main : c.main.shade(-0.06), bevel: 0.008) }
        let y: Float = 0.195, z0: Float = -0.66, z1: Float = 0.46
        for i in 0..<6 { column(s, -1.00 + Float(i) * 0.40, y, z0, 0.72, c.main) }
        for (i, h) in [Float(0.72), 0.72, 0.72, 0.30, 0.72, 0.44].enumerated() { column(s, -1.00 + Float(i) * 0.40, y, z1, h, c.main, capital: h > 0.7) }
        for z in [Float(-0.29), 0.09] { column(s, -1.00, y, z, 0.72, c.main); column(s, 1.00, y, z, z < 0 ? 0.72 : 0.20, c.main, capital: z < 0) }
        let top = y + 0.798
        s.box(2.20, 0.085, 0.17, 0, top, z0, c.main, bevel: 0.006)
        s.box(0.98, 0.085, 0.17, -0.61, top, z1, c.main, bevel: 0.006)
        s.box(0.17, 0.084, 0.96, -1.00, top, -0.10, c.main.shade(-0.03), bevel: 0.006)
        s.box(0.17, 0.084, 0.50, 1.00, top, -0.44, c.main.shade(-0.03), bevel: 0.006)
        // 左側山牆
        s.at(-1.00, top + 0.085, -0.10, yaw: -.pi / 2) {
            s.prism([(-0.08, 0), (0.08, 0), (0.08, 0.028), (-0.08, 0.028)], from: -0.66, to: 0.66, c.main)
            s.polygon([V3(-0.66, 0.028, 0.06), V3(0.66, 0.028, 0.06), V3(0, 0.27, 0.06)], c.second)
            s.polygon([V3(0.66, 0.028, -0.06), V3(-0.66, 0.028, -0.06), V3(0, 0.27, -0.06)], c.second)
            for k in [Float(-1), 1] { s.rod(V3(k * 0.66, 0.040, 0), V3(0, 0.285, 0), 0.040, c.main, seg: 4) }
        }
        // 女神像
        s.box(0.24, 0.13, 0.24, 0, y, -0.14, c.main, bevel: 0.008)
        s.lathe([(0.085, 0), (0.070, 0.10), (0.052, 0.24), (0.060, 0.33), (0.030, 0.39)], 0, y + 0.13, -0.14, c.main.shade(0.2), seg: 14)
        s.ball(0.040, 0, y + 0.555, -0.14, c.main.shade(0.2), seg: 10)
        s.rod(V3(0.04, y + 0.45, -0.14), V3(0.13, y + 0.60, -0.10), 0.018, c.main.shade(0.2))
        s.ball(0.026, 0.135, y + 0.62, -0.10, c.gold, seg: 8)
        // 倒落的石柱與雜草
        s.at(0.52, 0.090, 0.80, yaw: 0.25) { s.rod(V3(-0.17, 0, 0), V3(0.12, 0, 0), 0.058, c.main, seg: 12); s.rod(V3(0.17, -0.01, 0.02), V3(0.30, -0.01, 0.03), 0.055, c.main.shade(-0.05), seg: 12) }
        s.at(0.20, y, 0.28, yaw: 0.5, roll: 0.3) { s.box(0.18, 0.08, 0.14, 0, 0, 0, c.main.shade(-0.05), bevel: 0.008) }
        for (x, z) in [(Float(-1.28), Float(0.80)), (1.30, 0.66), (-0.40, 0.82), (1.32, -0.82), (-1.34, -0.76)] { s.bush(c, x, 0.03, z, 0.07, flower: c.white) }
        s.cypress(c, 1.34, 0.03, 0.02, 1.4)
        s.cypress(c, -1.34, 0.03, 0.10, 1.4)
    }

    private static func openTheater(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.grass.shade(0.06))
        // 以前方為舞台，座位往後一圈圈升高
        let cx: Float = 0, cz: Float = 0.34
        for row in 0..<6 {
            let r0: Float = 0.36 + Float(row) * 0.105, h: Float = 0.055 + Float(row) * 0.075
            for i in 0..<16 {
                let a0 = Float.pi * (1 + Float(i) / 16), a1 = Float.pi * (1 + Float(i + 1) / 16)
                // 走道
                let aisle = i == 4 || i == 11
                let low = aisle ? h - 0.035 : h, r1 = r0 + 0.107
                let ring: [(x: Float, z: Float)] = [(cx + cos(a0) * r0, cz + sin(a0) * r0), (cx + cos(a1) * r0, cz + sin(a1) * r0), (cx + cos(a1) * r1, cz + sin(a1) * r1), (cx + cos(a0) * r1, cz + sin(a0) * r1)]
                s.plate(ring, 0.030, low, aisle ? c.second : (row % 2 == 0 ? c.main : c.main.shade(-0.05)))
            }
        }
        s.cyl(0.33, 0.020, cx, 0.030, cz, c.second.shade(0.25), seg: 28)
        s.ring(0.27, 0.007, cx, 0.052, cz, c.main, flat: true, seg: 28)
        // 舞台
        s.box(1.36, 0.10, 0.34, 0, 0.030, 0.74, c.main, bevel: 0.008)
        s.steps(0, 0.49, 0.26, 0.07, 1, c.main.shade(-0.06), run: 0.06, y: 0.030)
        for x in [Float(-0.58), 0.58] {
            column(s, x, 0.13, 0.80, 0.34, c.main)
            s.at(x, 0.13, 0.72) { s.box(0.10, 0.26, 0.012, 0, 0.06, 0.010, c.accent, bevel: 0) }
        }
        s.cyl(0.010, 0.13, 0.10, 0.13, 0.70, c.iron, seg: 5)
        s.ball(0.018, 0.10, 0.27, 0.70, c.iron, seg: 7)
        s.box(0.10, 0.05, 0.08, -0.16, 0.13, 0.72, c.accent, bevel: 0.01)
        for (i, spot) in [(Float(3.5), Float(0.42)), (3.9, 0.62), (4.9, 0.52), (5.5, 0.72), (5.9, 0.42), (4.5, 0.83)].enumerated() {
            let row = Int((spot.1 - 0.36) / 0.105), r = 0.36 + (Float(row) + 0.5) * 0.105
            s.at(cx + cos(spot.0) * r, 0.030 + 0.055 + Float(row) * 0.075, cz + sin(spot.0) * r) {
                s.cone(0.026, 0.018, 0.055, 0, 0, 0, [c.accent, c.gold, IslePaint(0.30, 0.55, 0.80)][i % 3], seg: 8)
                s.ball(0.020, 0, 0.070, 0, IslePaint(0.99, 0.86, 0.74), seg: 8)
            }
        }
        for (x, z) in [(Float(-0.84), Float(-0.84)), (0.84, -0.84)] { s.cypress(c, x, 0.03, z, 1.5) }
        s.cypress(c, -0.86, 0.03, 0.84, 1.0)
        s.cypress(c, 0.86, 0.03, 0.84, 1.0)
    }

    private static func azureDome(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.corner, c.stone.shade(0.25))
        let blue = c.second.finished(.gloss)
        // 聖堂
        let nave = s.block(0.84, 0.50, 0.80, -0.46, 0.035, -0.50, c.main, bevel: 0.024)
        s.windows(nave, c, cols: 3, w: 0.10, h: 0.20, base: 0.18, .arch, sides: [.back, .left], frame: c.second)
        s.cyl(0.36, 0.13, -0.46, nave.top, -0.50, c.main, seg: 28)
        for i in 0..<12 { s.at(-0.46, nave.top + 0.02, -0.50, yaw: Float(i) / 12 * 2 * .pi) { s.at(0, 0, 0.355) { s.window(c, 0, 0, 0.055, 0.085, .arch, frame: c.second) } } }
        s.ring(0.37, 0.016, -0.46, nave.top + 0.13, -0.50, c.main, flat: true, seg: 32)
        s.ball(0.355, -0.46, nave.top + 0.13, -0.50, blue, sy: 0.96, from: 0.5, to: 1, seg: 32)
        s.cyl(0.050, 0.07, -0.46, nave.top + 0.465, -0.50, c.main, seg: 12)
        s.ball(0.052, -0.46, nave.top + 0.535, -0.50, blue, from: 0.5, to: 1, seg: 12)
        s.cyl(0.007, 0.14, -0.46, nave.top + 0.580, -0.50, c.gold, seg: 6)
        s.box(0.07, 0.012, 0.012, -0.46, nave.top + 0.665, -0.50, c.gold, bevel: 0)
        // 右翼與鐘塔
        let hall = s.block(0.90, 0.36, 0.64, 0.45, 0.035, -0.56, c.main, bevel: 0.022)
        s.face(hall) { s.door(c, -0.12, 0.16, 0.22, c.second, arch: true); s.window(c, 0.14, 0.11, 0.10, 0.14, .arch, frame: c.second); s.window(c, 0.33, 0.11, 0.10, 0.14, .arch, frame: c.second); blossom(s, c.tinted(IslePaint(0.91, 0.36, 0.62)), [(-0.34, 0.06), (-0.35, 0.15), (-0.33, 0.24), (-0.28, 0.31)], 0.05) }
        s.windows(hall, c, cols: 3, w: 0.10, h: 0.14, base: 0.13, .arch, sides: [.right, .back], frame: c.second)
        s.parapet(hall, c.main, floor: c.stone.shade(0.22), h: 0.04, over: 0.004)
        s.ball(0.18, 0.26, hall.top + 0.01, -0.60, blue, from: 0.5, to: 1, seg: 22)
        s.ball(0.022, 0.26, hall.top + 0.195, -0.60, c.main, seg: 7)
        let tower = s.block(0.26, 0.86, 0.26, 0.72, 0.035, -0.66, c.main, bevel: 0.016)
        s.windows(tower, c, cols: 1, w: 0.08, h: 0.14, base: 0.52, .arch, frame: c.second)
        for side in IsleSide.allCases { s.at(0.72, tower.top, -0.66, yaw: side.yaw) { s.at(0, 0, 0.105) { s.archway(0.12, 0.12, 0.050, 0.048, c.main, seg: 8) } } }
        s.lathe([(0.055, 0), (0.046, 0.02), (0.034, 0.065), (0.005, 0.09)], 0.72, tower.top + 0.07, -0.66, c.accent.finished(.metal), seg: 14)
        s.cyl(0.006, 0.10, 0.72, tower.top + 0.15, -0.66, c.iron, seg: 5)
        s.box(0.28, 0.026, 0.28, 0.72, tower.top + 0.232, -0.66, c.main, bevel: 0.006)
        s.ball(0.125, 0.72, tower.top + 0.255, -0.66, blue, from: 0.5, to: 1, seg: 18)
        s.cyl(0.006, 0.10, 0.72, tower.top + 0.37, -0.66, c.gold, seg: 5)
        // 前方階梯廣場
        let low = s.block(0.58, 0.26, 0.56, -0.54, 0.035, 0.20, c.main, bevel: 0.022)
        s.face(low) { s.door(c, 0.12, 0.13, 0.15, c.second, arch: false); s.window(c, -0.12, 0.09, 0.10, 0.11, .plain, frame: c.second) }
        s.windows(low, c, cols: 2, w: 0.10, h: 0.11, base: 0.09, .plain, sides: [.right, .left], frame: c.second)
        s.parapet(low, c.main, floor: c.stone.shade(0.22), h: 0.035, over: 0.004)
        s.table(c, -0.54, low.top + 0.014, 0.18, c.second, parasol: (c.second, c.main))
        for i in 0..<6 { s.box(0.10, 0.006, 0.08, -0.42 + Float(i % 2) * 0.03, 0.035, 0.52 + Float(i) * 0.072, c.stone, bevel: 0) }
        s.pot(c, -0.78, 0.035, 0.66, 1.8, IslePaint(0.91, 0.36, 0.62))
        s.pot(c, -0.22, 0.035, 0.60, 1.6, IslePaint(0.91, 0.36, 0.62))
        s.cypress(c, 0.50, 0.035, -0.14, 0.95)
        s.cypress(c, -0.84, 0.035, 0.84, 0.8)
        s.pot(c, 0.84, 0.035, -0.14, 1.5, IslePaint(0.91, 0.36, 0.62))
    }
}
