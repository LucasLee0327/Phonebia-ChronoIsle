import Foundation

/// 晨麥與風：農場、磨坊與剛出爐的早晨。
extension IsleSeriesArt {
    static let harvest: [IsleSeriesArt] = [
        IsleSeriesArt(.harvest, "scarecrow_field", "稻草人麥田", .ed1Common, .single, "#EBC35A", "#B5523B", "#5B8FB9", "他守了一整個夏天，從來沒看過手機", scarecrowField),
        IsleSeriesArt(.harvest, "farm_stand", "路邊蔬果攤", .ed1Common, .single, "#8DB45A", "#FFF4DC", "#E8703A", "自己拿、自己投錢，這裡相信每一個人", farmStand),
        IsleSeriesArt(.harvest, "chicken_coop", "雞舍早晨", .ed1Common, .single, "#C9653F", "#FFF4DC", "#F6BD60", "最準時的鬧鐘，不需要充電", chickenCoop),
        IsleSeriesArt(.harvest, "red_barn", "紅頂穀倉", .ed2Craft, .square, "#C0392F", "#F7F3E8", "#8C5A3C", "裝得下一整年的豐收與一點點驕傲", redBarn),
        IsleSeriesArt(.harvest, "sunflower_rows", "向日葵小徑", .ed2Craft, .duo, "#FFC93C", "#6B9E4A", "#8C5A3C", "它們只追著太陽，不追著通知", sunflowerRows),
        IsleSeriesArt(.harvest, "orchard_ladder", "蘋果園", .ed2Craft, .single, "#D9443A", "#5E9E4C", "#C99A5B", "最甜的那顆，總在多踏一階的地方", orchard),
        IsleSeriesArt(.harvest, "water_mill", "溪邊水車", .ed3Landmark, .duo, "#E9DCC3", "#7A5138", "#5DB1C9", "水一直流，輪子一直轉，日子就有了麵粉", waterMill),
        IsleSeriesArt(.harvest, "tractor_field", "拖拉機田壟", .ed3Landmark, .trio, "#3E9A58", "#F6C453", "#7A5138", "一壟一壟慢慢來，回頭已經是一大片", tractorField),
        IsleSeriesArt(.harvest, "harvest_manor", "豐收莊園", .ed4Wonder, .block, "#F6EBD3", "#A8553A", "#7FA65A", "長桌擺好了，就等一起辛苦過的人入座", harvestManor),
    ]

    private static func wheat(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, _ h: Float = 0.16) {
        s.cone(0.009, 0.006, h, x, y, z, paint.shade(-0.14), seg: 4)
        s.ball(0.024, x, y + h, z, paint, sx: 0.9, sy: 2.0, sz: 0.9, seg: 6)
        s.ball(0.016, x + 0.022, y + h * 0.72, z + 0.012, paint.shade(-0.08), sx: 0.8, sy: 2.0, sz: 0.8, seg: 5)
    }

    private static func scarecrowField(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.soil)
        for i in 0..<9 {
            for k in 0..<8 {
                let x: Float = -0.40 + Float(i) * 0.10 + (IsleScenery.noise(i, k) - 0.5) * 0.03, z: Float = -0.40 + Float(k) * 0.112
                if abs(x) < 0.17 && z > -0.14 && z < 0.44 { continue }
                wheat(s, x, 0.03, z, c.main.shade((IsleScenery.noise(k, i) - 0.5) * 0.2), 0.14 + IsleScenery.noise(i + 3, k) * 0.05)
            }
        }
        s.cyl(0.016, 0.52, 0, 0.03, 0.02, c.wood, seg: 7)
        s.rod(V3(-0.23, 0.40, 0.02), V3(0.23, 0.40, 0.02), 0.013, c.wood)
        s.cone(0.085, 0.065, 0.20, 0, 0.24, 0.02, c.accent, seg: 10)
        for side in [Float(-1), 1] {
            s.rod(V3(side * 0.05, 0.40, 0.02), V3(side * 0.18, 0.40, 0.02), 0.034, c.accent, seg: 9)
            for k in 0..<4 { s.rod(V3(side * 0.18, 0.40, 0.02), V3(side * 0.235, 0.37 + Float(k) * 0.018, 0.0 + Float(k % 2) * 0.04), 0.005, c.main, seg: 4) }
            s.box(0.018, 0.17, 0.006, side * 0.032, 0.25, 0.094, c.second, bevel: 0)
        }
        s.ring(0.058, 0.016, 0, 0.445, 0.02, c.second, flat: true, seg: 14)
        s.ball(0.075, 0, 0.525, 0.02, IslePaint(0.93, 0.80, 0.56), seg: 12)
        for side in [Float(-1), 1] { s.ball(0.010, side * 0.026, 0.538, 0.088, c.ink, seg: 5) }
        s.cone(0.012, 0.002, 0.03, 0, 0.518, 0.092, IslePaint(0.95, 0.55, 0.25), seg: 6)
        s.cyl(0.120, 0.012, 0, 0.575, 0.02, c.wood.shade(0.25), seg: 14)
        s.cone(0.065, 0.035, 0.085, 0, 0.585, 0.02, c.wood.shade(0.25), seg: 12)
        s.cyl(0.067, 0.018, 0, 0.588, 0.02, c.second, seg: 12)
        // 停在手臂上的烏鴉
        s.ball(0.026, 0.14, 0.455, 0.02, c.ink, sx: 1.3, seg: 7)
        s.ball(0.017, 0.170, 0.482, 0.02, c.ink, seg: 6)
        s.cone(0.006, 0.001, 0.020, 0.186, 0.478, 0.02, c.gold, seg: 5)
        for i in 0..<3 { s.cyl(0.040, 0.008, 0.02 * Float(i % 2), 0.035, 0.16 + Float(i) * 0.11, c.stone, seg: 8) }
    }

    private static func farmStand(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        s.box(0.74, 0.03, 0.60, 0, 0.03, -0.02, c.wood.shade(0.1))
        for x in [Float(-0.33), 0.33] { s.box(0.030, 0.58, 0.030, x, 0.06, -0.25, c.wood, bevel: 0.004); s.box(0.030, 0.46, 0.030, x, 0.06, 0.20, c.wood, bevel: 0.004) }
        s.box(0.66, 0.26, 0.022, 0, 0.06, -0.25, c.second.shade(-0.06), bevel: 0.003)
        let goods: [IslePaint] = [c.accent, IslePaint(0.86, 0.22, 0.24), c.main, IslePaint(0.98, 0.80, 0.30), IslePaint(0.52, 0.30, 0.56), c.leaf]
        for row in 0..<2 {
            let y: Float = row == 0 ? 0.16 : 0.25, z: Float = row == 0 ? 0.13 : -0.04
            s.at(0, y, z, pitch: 0.28) {
                s.box(0.62, 0.020, 0.17, 0, 0, 0, c.wood.shade(0.2), bevel: 0.003)
                for k in 0..<3 {
                    let x: Float = -0.20 + Float(k) * 0.20
                    s.box(0.18, 0.035, 0.145, x, 0.018, 0, c.wood.shade(0.05), bevel: 0.003)
                    for j in 0..<8 { s.ball(0.023, x - 0.058 + Float(j % 4) * 0.039, 0.058, -0.032 + Float(j / 4) * 0.062, goods[row * 3 + k].shade(Float(j % 3) * 0.08 - 0.06), seg: 7) }
                }
            }
            for x in [Float(-0.27), 0.27] { s.box(0.022, y - 0.055, 0.022, x, 0.06, z, c.wood, bevel: 0) }
        }
        s.at(0, 0, -0.26) { s.awning(0, 0.645, 0.78, 0.56, c.main.shade(-0.1), c.second, drop: 0.14) }
        s.box(0.80, 0.022, 0.030, 0, 0.636, -0.262, c.wood, bevel: 0.003)
        s.at(0, 0.455, 0.222) { s.sign(0, -0.02, 0.34, 0.085, c.wood.shade(-0.2), c.cream, out: 0, strokes: 4) }
        s.ball(0.060, -0.28, 0.085, 0.37, c.accent, sy: 0.82, seg: 10)
        s.cyl(0.008, 0.03, -0.28, 0.125, 0.37, c.darkLeaf, seg: 5)
        s.ball(0.045, -0.17, 0.070, 0.38, c.accent.shade(0.1), sy: 0.82, seg: 9)
        s.cyl(0.006, 0.022, -0.17, 0.10, 0.38, c.darkLeaf, seg: 5)
        s.barrel(c, 0.34, 0.03, 0.36)
        for i in 0..<5 { let a = Float(i) * 1.26; s.ball(0.018, 0.34 + cos(a) * 0.018, 0.122, 0.36 + sin(a) * 0.018, IslePaint(0.86, 0.22, 0.24), seg: 6) }
    }

    private static func chickenCoop(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        for x in [Float(-0.24), 0.08] { for z in [Float(-0.34), -0.08] { s.box(0.03, 0.12, 0.03, x, 0.03, z, c.wood, bevel: 0) } }
        let b = s.block(0.42, 0.26, 0.34, -0.08, 0.14, -0.21, c.main)
        for side in IsleSide.allCases { s.face(b, side) { for k in [Float(-1), 1] { s.box(0.018, 0.26, 0.012, k * (b.width(side) / 2 - 0.009), 0, 0, c.second, bevel: 0) } } }
        s.face(b) {
            s.box(0.12, 0.14, 0.022, 0.08, 0.02, 0, c.second, bevel: 0)
            s.box(0.09, 0.12, 0.026, 0.08, 0.02, 0, c.ink, bevel: 0)
            s.window(c, -0.10, 0.09, 0.08, 0.08)
        }
        s.windows(b, c, cols: 1, w: 0.10, h: 0.08, base: 0.10, sides: [.right, .back, .left])
        s.gableRoof(b, 0.16, c.slate, wall: c.main, over: 0.05, ribs: 6)
        s.at(0, 0.145, -0.03, pitch: 0.52) { s.box(0.10, 0.012, 0.25, 0, 0, 0.125, c.wood.shade(0.2), bevel: 0.002); for i in 0..<5 { s.box(0.10, 0.008, 0.008, 0, 0.012, 0.03 + Float(i) * 0.048, c.wood.shade(-0.1), bevel: 0) } }
        // 圍籬
        s.fence(V3(-0.42, 0.03, 0.42), V3(0.42, 0.03, 0.42), 7, c.second, h: 0.11)
        s.fence(V3(0.42, 0.03, 0.42), V3(0.42, 0.03, -0.42), 7, c.second, h: 0.11)
        s.fence(V3(-0.42, 0.03, 0.42), V3(-0.42, 0.03, -0.02), 4, c.second, h: 0.11)
        func hen(_ x: Float, _ z: Float, _ yaw: Float, _ k: Float, _ paint: IslePaint) {
            s.at(x, 0.03, z, yaw: yaw) {
                for side in [Float(-1), 1] { s.cyl(0.004 * k, 0.03 * k, side * 0.014 * k, 0, 0, c.gold, seg: 4) }
                s.ball(0.045 * k, 0, 0.065 * k, 0, paint, sy: 0.9, sz: 1.2, seg: 10)
                s.at(0, 0.08 * k, -0.045 * k, pitch: -0.6) { s.cone(0.026 * k, 0.010 * k, 0.05 * k, 0, 0, 0, paint.shade(-0.06), seg: 7) }
                s.ball(0.026 * k, 0, 0.122 * k, 0.040 * k, paint, seg: 9)
                s.ball(0.010 * k, 0, 0.148 * k, 0.038 * k, c.vermilion, sz: 1.6, seg: 5)
                s.at(0, 0.120 * k, 0.062 * k, pitch: .pi / 2) { s.cone(0.008 * k, 0.001, 0.02 * k, 0, 0, 0, c.gold, seg: 5) }
            }
        }
        hen(0.18, 0.18, 0.5, 1.15, c.white)
        hen(-0.20, 0.24, 1.7, 1.0, IslePaint(0.82, 0.50, 0.28))
        hen(0.30, 0.02, -0.7, 0.95, c.white)
        for (x, z) in [(Float(0.04), Float(0.28)), (-0.02, 0.33), (0.08, 0.34)] { s.ball(0.020, x, 0.045, z, c.accent, seg: 7); s.ball(0.012, x + 0.010, 0.066, z + 0.010, c.accent, seg: 6) }
        s.box(0.14, 0.03, 0.05, -0.30, 0.03, 0.10, c.wood, bevel: 0.003)
        s.box(0.12, 0.006, 0.035, -0.30, 0.06, 0.10, c.accent, bevel: 0)
        s.cyl(0.05, 0.10, 0.28, 0.03, -0.28, c.main.shade(0.4), seg: 10)
    }

    private static func gambrel(_ s: IsleSculptor, _ b: IsleBlock, _ rise: Float, _ paint: IslePaint, wall: IslePaint, trim: IslePaint) {
        // 折線屋頂：山牆朝正面
        let w = b.w / 2, h1 = rise * 0.62, x1 = w * 0.66, t: Float = 0.034
        s.at(b.x, b.top, b.z, yaw: .pi / 2) {
            let half = b.d / 2, end = half + 0.05
            s.prism([(-w, 0), (w, 0), (x1, h1), (-x1, h1)], from: -half, to: half, wall)
            s.prism([(-x1, h1), (x1, h1), (0, rise)], from: -half, to: half, wall)
            for side in [Float(1), -1] {
                s.prism([(side * x1, h1), (side * (w + 0.035), -0.05), (side * (w + 0.065), -0.035), (side * (x1 + 0.022), h1 + t)], from: -end, to: end, paint)
                s.prism([(0, rise), (side * x1, h1), (side * (x1 + 0.022), h1 + t), (0, rise + t)], from: -end, to: end, paint.shade(0.10))
                for i in 0..<9 {
                    let x = -end + end * 2 * (Float(i) + 0.5) / 9
                    s.rod(V3(x, h1 + t - 0.002, side * (x1 + 0.020)), V3(x, -0.036, side * (w + 0.064)), 0.006, paint.shade(0.2), seg: 4)
                    s.rod(V3(x, rise + t, 0), V3(x, h1 + t - 0.002, side * (x1 + 0.020)), 0.006, paint.shade(0.24), seg: 4)
                }
            }
            s.box(end * 2, 0.026, 0.05, 0, rise + t - 0.012, 0, trim, bevel: 0.004)
        }
    }

    private static func redBarn(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.grass)
        let b = s.block(1.00, 0.52, 1.16, -0.28, 0.035, -0.18, c.main)
        for side in IsleSide.allCases {
            s.face(b, side) {
                let n = Int(b.width(side) / 0.09)
                for i in 1..<n { s.box(0.007, 0.51, 0.008, b.width(side) * (Float(i) / Float(n) - 0.5), 0, 0, c.main.shade(-0.16), bevel: 0) }
                for k in [Float(-1), 1] { s.box(0.032, 0.52, 0.016, k * (b.width(side) / 2 - 0.015), 0, 0, c.second, bevel: 0) }
                s.box(b.width(side) + 0.01, 0.05, 0.014, 0, 0, 0, c.stone.shade(-0.1), bevel: 0)
            }
        }
        s.face(b) {
            // X 字大門
            for k in [Float(-1), 1] {
                s.at(k * 0.14, 0, 0) {
                    s.box(0.27, 0.40, 0.024, 0, 0, 0, c.second, bevel: 0)
                    s.box(0.235, 0.365, 0.030, 0, 0.017, 0, c.main.shade(-0.08), bevel: 0)
                    for r in [Float(-1), 1] { s.at(0, 0.20, 0.012, roll: r * 0.575) { s.box(0.020, 0.42, 0.012, 0, -0.21, 0, c.second, bevel: 0) } }
                }
            }
            s.at(0, 0.60, 0) { s.box(0.24, 0.20, 0.024, 0, 0, 0, c.second, bevel: 0); s.box(0.20, 0.165, 0.030, 0, 0.017, 0, c.ink, bevel: 0); s.box(0.12, 0.10, 0.034, -0.02, 0.018, 0, IslePaint(0.92, 0.76, 0.40), bevel: 0) }
            s.box(0.05, 0.045, 0.24, 0, 0.94, 0.06, c.accent, bevel: 0.004)
            s.rod(V3(0, 0.945, 0.15), V3(0, 0.82, 0.15), 0.005, c.ink, seg: 4)
        }
        s.windows(b, c, cols: 3, w: 0.14, h: 0.14, base: 0.22, sides: [.right, .back, .left])
        gambrel(s, b, 0.50, c.slate, wall: c.main, trim: c.second)
        // 圓筒倉
        s.cyl(0.24, 0.94, 0.62, 0.035, -0.50, c.steel.finished(.matte), seg: 20)
        for i in 1..<6 { s.cyl(0.247, 0.016, 0.62, 0.035 + Float(i) * 0.16, -0.50, c.stone, seg: 20) }
        s.ball(0.24, 0.62, 0.975, -0.50, c.main, sy: 0.72, from: 0.5, to: 1, seg: 20)
        s.ball(0.030, 0.62, 1.15, -0.50, c.second, seg: 7)
        for i in 0..<9 { s.box(0.07, 0.008, 0.012, 0.62, 0.10 + Float(i) * 0.095, -0.252, c.iron, bevel: 0) }
        // 乾草捲
        for (x, z, y) in [(Float(0.50), Float(0.36), Float(0.16)), (0.80, 0.34, 0.16), (0.65, 0.35, 0.37)] {
            s.at(x, y, z, pitch: .pi / 2) { s.cyl(0.125, 0.22, 0, -0.11, 0, IslePaint(0.92, 0.76, 0.40), seg: 16); s.cyl(0.075, 0.226, 0, -0.113, 0, IslePaint(0.84, 0.66, 0.32), seg: 14) }
        }
        s.fence(V3(-0.90, 0.035, 0.90), V3(-0.52, 0.035, 0.90), 3, c.second, h: 0.15)
        s.fence(V3(0.0, 0.035, 0.90), V3(0.90, 0.035, 0.90), 6, c.second, h: 0.15)
        s.fence(V3(0.90, 0.035, 0.90), V3(0.90, 0.035, 0.02), 6, c.second, h: 0.15)
        for i in 0..<3 { s.box(0.30, 0.006, 0.10, -0.28, 0.033, 0.50 + Float(i) * 0.14, c.soil.shade(0.15), bevel: 0) }
        // 風信雞
        s.cyl(0.006, 0.14, -0.28, 1.08, 0.10, c.iron, seg: 5)
        s.box(0.10, 0.010, 0.010, -0.28, 1.16, 0.10, c.gold, bevel: 0)
        s.ball(0.026, -0.28, 1.225, 0.10, c.gold, sx: 1.3, sz: 0.4, seg: 8)
    }

    private static func sunflowerRows(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass)
        for i in 0..<8 { s.box(0.18, 0.010, 0.17, -0.82 + Float(i) * 0.235, 0.035, 0.06, c.sand.shade(Float(i % 2) * 0.06 - 0.05), bevel: 0.003) }
        func flower(_ x: Float, _ z: Float, _ h: Float, _ k: Float) {
            s.cyl(0.010, h, x, 0.035, z, c.second, seg: 5)
            for side in [Float(-1), 1] { s.ball(0.034, x + side * 0.032, 0.035 + h * (side > 0 ? 0.42 : 0.58), z + 0.008, c.second.shade(0.08), sy: 0.35, sz: 0.6, seg: 6) }
            s.at(x, 0.035 + h, z, yaw: 0.45, pitch: 0.95) {
                for i in 0..<10 { s.at(0, 0, 0, yaw: Float(i) / 10 * 2 * .pi) { s.ball(0.030 * k, 0.056 * k, 0.004, 0, c.main.shade(Float(i % 2) * 0.12), sx: 1.15, sy: 0.28, sz: 0.52, seg: 6) } }
                s.ball(0.040 * k, 0, 0.006, 0, c.accent.shade(-0.2), sy: 0.5, seg: 10)
            }
        }
        for row in 0..<3 {
            for i in 0..<9 {
                let z: Float = [-0.36, -0.20, 0.33][row]
                let x: Float = -0.84 + Float(i) * 0.21 + (row == 1 ? 0.09 : 0)
                if x > 0.90 { continue }
                flower(x, z + (IsleScenery.noise(i, row) - 0.5) * 0.04, (row == 2 ? 0.20 : 0.36 - Float(row) * 0.07) + IsleScenery.noise(i, row + 5) * 0.06, row == 2 ? 0.85 : 1.05)
            }
        }
        // 畫架
        for side in [Float(-1), 1] { s.rod(V3(0.52 + side * 0.07, 0.035, 0.12), V3(0.52, 0.34, 0.04), 0.008, c.accent) }
        s.rod(V3(0.52, 0.035, -0.06), V3(0.52, 0.32, 0.04), 0.008, c.accent)
        s.at(0.52, 0.145, 0.10, pitch: -0.24) {
            s.box(0.19, 0.145, 0.012, 0, 0, 0, c.white, bevel: 0)
            s.box(0.17, 0.060, 0.016, 0, 0.010, 0, c.second, bevel: 0)
            s.box(0.17, 0.060, 0.016, 0, 0.072, 0, c.water, bevel: 0)
            for i in 0..<4 { s.ball(0.014, -0.06 + Float(i) * 0.04, 0.068, 0.008, c.main, sz: 0.4, seg: 6) }
        }
        s.cyl(0.032, 0.07, 0.34, 0.035, 0.14, c.wood, seg: 9)
    }

    private static func orchard(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let y: Float = 0.03
        s.cone(0.075, 0.048, 0.36, -0.10, y, -0.10, c.wood, seg: 10)
        s.rod(V3(-0.10, 0.30, -0.10), V3(0.08, 0.50, 0), 0.024, c.wood)
        s.rod(V3(-0.10, 0.30, -0.10), V3(-0.24, 0.48, -0.04), 0.022, c.wood)
        let puffs: [(Float, Float, Float, Float)] = [(-0.10, 0.62, -0.10, 0.23), (0.12, 0.54, 0.02, 0.17), (-0.26, 0.54, -0.02, 0.15), (-0.06, 0.55, 0.12, 0.15), (-0.04, 0.78, -0.10, 0.16), (-0.02, 0.54, -0.28, 0.14)]
        for (i, p) in puffs.enumerated() { s.ball(p.3, p.0, p.1, p.2, c.second.shade(Float(i % 3) * 0.07 - 0.04), sy: 0.88, seg: 13) }
        let apples: [(Float, Float, Float)] = [(0.05, 0.60, 0.155), (0.22, 0.50, 0.13), (-0.10, 0.52, 0.265), (-0.27, 0.58, 0.12), (0.03, 0.47, 0.245), (0.27, 0.58, 0.04), (0.06, 0.80, 0.03), (-0.13, 0.70, 0.115), (-0.36, 0.48, 0.06), (0.15, 0.68, -0.04)]
        for a in apples { s.ball(0.028, a.0, a.1, a.2, c.main, seg: 8) }
        // 梯子靠著樹
        s.at(0.30, y, 0.16, yaw: 0.9, pitch: -0.30) {
            for side in [Float(-1), 1] { s.box(0.014, 0.52, 0.014, side * 0.050, 0, 0, c.accent, bevel: 0) }
            for i in 0..<6 { s.box(0.10, 0.012, 0.012, 0, 0.05 + Float(i) * 0.082, 0, c.accent.shade(-0.1), bevel: 0) }
        }
        s.crate(c, -0.26, y, 0.30, c.main, yaw: 0.25)
        s.crate(c, -0.12, y, 0.36, c.main, yaw: -0.1)
        for (x, z) in [(Float(0.06), Float(0.34)), (0.14, 0.38), (-0.36, 0.14)] { s.ball(0.024, x, y + 0.020, z, c.main, seg: 7) }
        s.fence(V3(-0.43, y, -0.43), V3(0.43, y, -0.43), 6, c.cream, h: 0.13)
        s.fence(V3(-0.43, y, -0.43), V3(-0.43, y, 0.40), 6, c.cream, h: 0.13)
    }

    private static func waterMill(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(2.4)
        s.pad(.duo, c.grass)
        s.box(1.92, 0.012, 0.28, 0, 0.030, 0.27, c.accent.finished(.gloss), bevel: 0)
        for i in 0..<14 { s.ball(0.036, -0.90 + Float(i) * 0.139, 0.040, i % 2 == 0 ? 0.11 : 0.43, c.stone.shade(Float(i % 3) * 0.06 - 0.1), sy: 0.7, seg: 6) }
        for i in 0..<5 { s.box(0.11, 0.004, 0.012, -0.72 + Float(i) * 0.36, 0.042, 0.24 + Float(i % 2) * 0.07, c.white, bevel: 0) }
        let base = s.block(0.90, 0.20, 0.44, 0.24, 0.030, -0.20, c.stone.shade(-0.06))
        let b = s.block(0.86, 0.30, 0.40, 0.24, base.top, -0.20, c.main)
        for side in IsleSide.allCases {
            s.face(b, side) {
                let w = b.width(side)
                for k in 0...3 { s.box(0.022, 0.30, 0.014, w * (Float(k) / 3 - 0.5) * 0.975, 0, 0, c.second, bevel: 0) }
                for t in [Float(0), 0.278] { s.box(w + 0.01, 0.022, 0.014, 0, t, 0, c.second, bevel: 0) }
            }
        }
        s.windows(b, c, cols: 3, w: 0.11, h: 0.11, base: 0.10)
        s.face(base, .right) { s.door(c, 0, 0.13, 0.17, c.second) }
        s.gableRoof(b, 0.26, IslePaint(0.62, 0.38, 0.30), wall: c.main, over: 0.06, ribs: 9)
        s.chimney(0.50, 0.66, -0.28, c.stone, h: 0.16)
        // 水車：軸沿 z，轉動面朝正面
        s.rod(V3(-0.42, 0.36, -0.06), V3(-0.42, 0.36, 0.42), 0.022, c.darkWood, seg: 8)
        s.box(0.06, 0.34, 0.05, -0.42, 0.030, 0.42, c.second, bevel: 0.004)
        s.moving(.spinZ(symmetry: 12), -0.42, 0.36, 0.27) {
            for z in [Float(-0.075), 0.075] {
                s.ring(0.27, 0.014, 0, 0, z, c.second, seg: 24)
                s.ring(0.19, 0.008, 0, 0, z, c.second.shade(0.1), seg: 20)
            }
            for i in 0..<12 {
                s.at(0, 0, 0, roll: Float(i) / 12 * 2 * .pi) {
                    s.box(0.012, 0.27, 0.012, 0, 0, 0.075, c.second, bevel: 0)
                    s.box(0.012, 0.27, 0.012, 0, 0, -0.075, c.second, bevel: 0)
                    s.box(0.014, 0.095, 0.150, 0, 0.190, 0, c.wood.shade(0.15), bevel: 0)
                }
            }
        }
        // 引水槽
        s.box(0.50, 0.018, 0.14, -0.70, 0.655, 0.27, c.wood, bevel: 0.002)
        for z in [Float(0.205), 0.335] { s.box(0.50, 0.050, 0.014, -0.70, 0.66, z, c.wood.shade(-0.1), bevel: 0) }
        s.box(0.49, 0.010, 0.115, -0.70, 0.672, 0.27, c.accent.finished(.gloss), bevel: 0)
        for x in [Float(-0.90), -0.74] { for z in [Float(0.20), 0.34] { s.box(0.022, 0.64, 0.022, x, 0.03, z, c.second, bevel: 0) } }
        s.tree(c, -0.78, 0.03, -0.26, 1.15)
        s.bush(c, -0.46, 0.03, -0.36, 0.07, flower: c.pink)
        s.box(0.10, 0.09, 0.08, 0.84, 0.03, 0.02, c.cream.shade(-0.1), bevel: 0.03)
        s.box(0.09, 0.08, 0.08, 0.84, 0.115, 0.01, c.cream.shade(-0.05), bevel: 0.03)
    }

    private static func tractorField(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.soil)
        for i in 0..<6 {
            let z: Float = -0.38 + Float(i) * 0.152
            s.prism([(z - 0.055, 0.030), (z + 0.055, 0.030), (z + 0.022, 0.066), (z - 0.022, 0.066)], from: -1.42, to: 1.42, c.soil.shade(i % 2 == 0 ? 0.10 : 0.04))
        }
        // 已長出作物的一側
        for i in 0..<6 {
            let z: Float = -0.38 + Float(i) * 0.152
            for k in 0..<8 {
                let x: Float = -1.36 + Float(k) * 0.155
                if i < 2 { s.ball(0.042, x, 0.080, z, c.leaf.shade(Float(k % 3) * 0.08), sy: 0.75, seg: 7); s.ball(0.022, x, 0.103, z, IslePaint(0.70, 0.86, 0.54), seg: 6) } else if i < 4 {
                    s.cone(0.022, 0.002, 0.075, x, 0.060, z, c.leaf.shade(Float(k % 2) * 0.1), seg: 5)
                    s.ball(0.016, x, 0.064, z + 0.01, IslePaint(0.96, 0.52, 0.22), seg: 6)
                } else { wheat(s, x, 0.060, z, c.second, 0.13 + IsleScenery.noise(k, i) * 0.04); wheat(s, x + 0.06, 0.060, z + 0.02, c.second.shade(-0.06), 0.12) }
            }
        }
        // 拖拉機朝 +x
        let green = c.main, x: Float = 0.58, z: Float = -0.02
        for side in [Float(-1), 1] {
            s.at(x - 0.16, 0.200, z + side * 0.165, yaw: 0) {
                s.disc(0.145, 0.075, 0, 0, side > 0 ? 0 : -0.075, c.ink, seg: 20)
                s.disc(0.080, 0.083, 0, 0, side > 0 ? 0 : -0.083, c.second, seg: 16)
                for i in 0..<12 { s.at(0, 0, side * 0.0375, roll: Float(i) / 12 * 2 * .pi) { s.box(0.024, 0.014, 0.078, 0, 0.140, 0, c.ink.shade(0.1), bevel: 0) } }
            }
            s.disc(0.080, 0.050, x + 0.26, 0.135, z + side * 0.145 + (side > 0 ? 0 : -0.050), c.ink, seg: 16)
            s.disc(0.042, 0.058, x + 0.26, 0.135, z + side * 0.145 + (side > 0 ? 0 : -0.058), c.second, seg: 12)
            s.box(0.25, 0.020, 0.09, x - 0.16, 0.35, z + side * 0.20, green, bevel: 0.008)
        }
        s.rod(V3(x - 0.16, 0.200, z - 0.18), V3(x - 0.16, 0.200, z + 0.18), 0.030, c.iron)
        s.rod(V3(x + 0.26, 0.135, z - 0.16), V3(x + 0.26, 0.135, z + 0.16), 0.016, c.iron)
        s.box(0.64, 0.07, 0.15, x + 0.06, 0.175, z, c.iron, bevel: 0.006)
        s.box(0.33, 0.15, 0.20, x + 0.20, 0.235, z, green, bevel: 0.024)
        s.box(0.014, 0.10, 0.15, x + 0.366, 0.255, z, c.ink, bevel: 0)
        for side in [Float(-1), 1] { s.ball(0.020, x + 0.368, 0.345, z + side * 0.055, c.bulb, seg: 7); s.box(0.24, 0.020, 0.008, x + 0.20, 0.30, z + side * 0.100, c.second, bevel: 0) }
        s.cyl(0.013, 0.20, x + 0.24, 0.38, z, c.iron, seg: 7)
        s.smoke(x + 0.24, 0.60, z)
        s.box(0.24, 0.06, 0.26, x - 0.12, 0.24, z, green, bevel: 0.01)
        for (dx, dz) in [(Float(-0.23), Float(-0.115)), (-0.23, 0.115), (0.0, -0.115), (0.0, 0.115)] { s.rod(V3(x + dx, 0.29, z + dz), V3(x + dx * 0.94, 0.60, z + dz), 0.011, green) }
        s.box(0.32, 0.026, 0.31, x - 0.11, 0.595, z, green, bevel: 0.010)
        s.box(0.10, 0.02, 0.13, x - 0.14, 0.325, z, c.ink, bevel: 0.006)
        s.box(0.02, 0.12, 0.13, x - 0.19, 0.335, z, c.ink, bevel: 0.006)
        s.ring(0.040, 0.007, x - 0.005, 0.400, z, c.ink, flat: true, seg: 12)
        s.rod(V3(x + 0.03, 0.34, z), V3(x - 0.005, 0.40, z), 0.007, c.iron)
        // 犁
        s.rod(V3(x - 0.24, 0.17, z), V3(x - 0.46, 0.14, z), 0.016, c.iron)
        s.box(0.04, 0.03, 0.46, x - 0.46, 0.125, z, c.vermilion, bevel: 0.004)
        for i in 0..<4 { s.rod(V3(x - 0.46, 0.13, z - 0.18 + Float(i) * 0.12), V3(x - 0.50, 0.055, z - 0.18 + Float(i) * 0.12), 0.012, c.steel) }
        s.box(0.03, 0.17, 0.03, 1.34, 0.03, 0.36, c.wood, bevel: 0)
        s.at(1.34, 0.15, 0.376) { s.sign(0, 0, 0.14, 0.08, c.cream, c.main, out: 0, strokes: 2) }
    }

    private static func harvestManor(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.grass)
        s.box(2.30, 0.012, 0.66, -0.10, 0.032, 0.50, c.sand, bevel: 0)
        let body = s.block(1.50, 0.56, 0.72, -0.10, 0.035, -0.46, c.main)
        let wing = s.block(0.58, 0.44, 0.96, 1.00, 0.035, -0.34, c.main.shade(-0.04))
        for (b, n) in [(body, 2), (wing, 1)] {
            for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.012, 0.07, 0.016, 0, 0, 0, c.stone.shade(-0.06), bevel: 0) } }
            s.windows(b, c, cols: n == 2 ? 5 : 2, rows: n, w: 0.13, h: 0.15, base: 0.13, step: 0.25, .shutters, skip: n == 2 ? [2] : [])
        }
        s.face(body) {
            s.door(c, 0, 0.18, 0.24, c.second, arch: true)
            for side in [Float(-1), 1] { s.pot(c, side * 0.19, 0, 0.06, 1.4, c.pink) }
            for i in 0..<7 { s.ball(0.040, -0.42 + Float(i % 2) * 0.02, 0.05 + Float(i) * 0.075, 0.012, c.accent.shade(Float(i % 3) * 0.08), sz: 0.5, seg: 7) }
        }
        s.hipRoof(body, 0.34, c.second, over: 0.07)
        s.gableRoof(wing, 0.24, c.second.shade(0.06), wall: c.main.shade(-0.04), over: 0.06, alongZ: true, ribs: 8)
        for x in [Float(-0.52), 0.06, 0.32] {
            s.at(x, body.top + 0.10, -0.235) {
                s.gable(0.20, 0.11, 0.24, 0, 0.13, 0, c.second.shade(0.1), wall: c.main, alongZ: true)
                s.box(0.17, 0.14, 0.20, 0, 0, 0, c.main, bevel: 0.004)
                s.at(0, 0.02, 0.10) { s.window(c, 0, 0, 0.09, 0.10) }
            }
        }
        s.chimney(-0.62, 0.72, -0.56, c.brick, h: 0.30)
        s.chimney(0.42, 0.72, -0.60, c.brick, h: 0.30, smoking: false)
        // 長桌宴
        s.box(0.94, 0.022, 0.20, -0.16, 0.125, 0.52, c.white, bevel: 0.004)
        s.box(0.95, 0.005, 0.07, -0.16, 0.147, 0.52, c.accent, bevel: 0)
        for x in [Float(-0.56), 0.24] { s.box(0.03, 0.09, 0.15, x, 0.04, 0.52, c.wood, bevel: 0) }
        for z in [Float(0.35), 0.69] { s.box(0.90, 0.016, 0.06, -0.16, 0.082, z, c.wood.shade(0.1), bevel: 0.003); for x in [Float(-0.5), 0.18] { s.box(0.025, 0.045, 0.05, x, 0.04, z, c.wood, bevel: 0) } }
        for i in 0..<5 {
            let x: Float = -0.52 + Float(i) * 0.18
            for z in [Float(0.455), 0.585] { s.cyl(0.026, 0.005, x, 0.147, z, c.second.shade(0.3), seg: 9) }
            s.ball(0.022, x + 0.09, 0.165, 0.52, [c.vermilion, c.gold, IslePaint(0.52, 0.30, 0.56), c.leaf, c.gold][i], sy: 0.8, seg: 7)
        }
        for x in [Float(-0.74), 0.42] { for z in [Float(0.30), 0.74] { s.cyl(0.012, 0.42, x, 0.035, z, c.darkWood, seg: 6) } }
        let warm = [c.bulb]
        s.bulbs(V3(-0.74, 0.45, 0.30), V3(0.42, 0.45, 0.30), 9, warm, sag: 0.04)
        s.bulbs(V3(-0.74, 0.45, 0.74), V3(0.42, 0.45, 0.74), 9, warm, sag: 0.04)
        s.bulbs(V3(-0.74, 0.45, 0.30), V3(-0.74, 0.45, 0.74), 3, warm, sag: 0.03)
        s.bulbs(V3(0.42, 0.45, 0.30), V3(0.42, 0.45, 0.74), 3, warm, sag: 0.03)
        // 葡萄架、樹、噴泉
        for i in 0..<4 {
            let x: Float = 0.74 + Float(i) * 0.18
            s.fence(V3(x, 0.035, 0.34), V3(x, 0.035, 0.84), 3, c.wood, h: 0.16)
            for k in 0..<4 { s.ball(0.052, x, 0.150, 0.38 + Float(k) * 0.14, c.accent.shade(Float(k % 2) * 0.1 - 0.05), sy: 0.9, seg: 7); s.ball(0.020, x + 0.035, 0.108, 0.41 + Float(k) * 0.14, IslePaint(0.46, 0.28, 0.56), sy: 1.3, seg: 6) }
        }
        s.cypress(c, -1.06, 0.035, -0.72, 1.5)
        s.cypress(c, -1.28, 0.035, -0.52, 1.3)
        s.tree(c, -1.16, 0.035, 0.02, 1.3, c.accent)
        s.tree(c, -1.18, 0.035, 0.70, 1.1, IslePaint(0.92, 0.66, 0.30))
        s.roundPond(0.14, -0.94, 0.035, 0.36, rim: c.stone, water: c.water, h: 0.05)
        s.cyl(0.018, 0.12, -0.94, 0.08, 0.36, c.stone, seg: 8)
        s.cone(0.030, 0.060, 0.03, -0.94, 0.19, 0.36, c.stone, seg: 12)
        s.ball(0.024, -0.94, 0.235, 0.36, c.water, seg: 8)
    }
}
