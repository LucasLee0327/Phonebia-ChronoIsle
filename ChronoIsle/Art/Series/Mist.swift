import Foundation

/// 霧都舊夢：紅電話亭、雨傘與準時的鐘聲。
extension IsleSeriesArt {
    static let mist: [IsleSeriesArt] = [
        IsleSeriesArt(.mist, "red_phone_box", "紅色電話亭", .ed1Common, .single, "#C8202F", "#F3E9D2", "#FFE08A", "以前的電話，不會跟著你走", phoneBox),
        IsleSeriesArt(.mist, "news_stand", "街角報攤", .ed1Common, .single, "#2F6B4F", "#F3E9D2", "#D9533F", "昨天的新聞，今天讀也不遲", newsStand),
        IsleSeriesArt(.mist, "umbrella_shop", "雨傘修理店", .ed1Common, .single, "#3B4A6B", "#E9C46A", "#C8202F", "下雨不是壞天氣，只是要帶傘", umbrellaShop),
        IsleSeriesArt(.mist, "tea_parlour", "四點鐘茶室", .ed1Common, .single, "#B9D8C2", "#F8F1E0", "#D98CA0", "四點到了，什麼事都先放一放", teaParlour),
        IsleSeriesArt(.mist, "brick_terrace", "紅磚連棟", .ed1Common, .duo, "#A9523F", "#F3E9D2", "#2C3E63", "每一扇門，都漆著主人喜歡的顏色", brickTerrace),
        IsleSeriesArt(.mist, "double_decker", "雙層巴士", .ed2Craft, .duo, "#CC2231", "#F3E9D2", "#FFD166", "上層第一排，是全城最好的座位", doubleDecker),
        IsleSeriesArt(.mist, "detective_flat", "偵探寓所", .ed2Craft, .single, "#8A5A44", "#F3E9D2", "#2E3A4F", "最難找的東西，是剛剛還在的專心", detectiveFlat),
        IsleSeriesArt(.mist, "velvet_theatre", "天鵝絨劇院", .ed2Craft, .square, "#E8D9BE", "#9E2A3B", "#F2C14E", "燈光暗下前，請將手機關機", velvetTheatre),
        IsleSeriesArt(.mist, "tower_bridge", "雙塔吊橋", .ed3Landmark, .quad, "#CDBFA6", "#5C8FB8", "#F2C14E", "橋會打開，讓大船先過；不急的事也是", towerBridge),
        IsleSeriesArt(.mist, "steam_viaduct", "高架蒸汽火車", .ed3Landmark, .trio, "#A9694F", "#2F6B4F", "#F2C14E", "白煙拉得很長，像一句說不完的話", steamViaduct),
    ]

    private static func cobble(_ s: IsleSculptor, _ c: IslePalette, _ footprint: IsleFootprint) { s.pad(footprint, IslePaint(0.60, 0.61, 0.66)) }

    /// 老式煤氣街燈。
    private static func gaslight(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ h: Float = 0.40) {
        s.cone(0.026, 0.014, 0.07, x, 0.034, z, c.ink, seg: 8); s.cyl(0.009, h, x, 0.034, z, c.ink, seg: 7)
        s.cone(0.018, 0.030, 0.060, x, h + 0.030, z, c.bulb, seg: 6); s.cone(0.036, 0.006, 0.034, x, h + 0.090, z, c.ink, seg: 6); s.ball(0.008, x, h + 0.130, z, c.ink, seg: 5)
        s.box(0.07, 0.008, 0.008, x, h - 0.02, z, c.ink, bevel: 0)
    }

    /// 牆面磚紋：稀疏的深淺磚，不鋪滿。
    private static func bricks(_ s: IsleSculptor, _ b: IsleBlock, _ paint: IslePaint) {
        for side in IsleSide.allCases { s.face(b, side) { let w = b.width(side); for i in 0..<Int(w * b.h * 46) { let x = (IsleScenery.noise(i, 11 + Int(side.yaw * 3)) - 0.5) * (w - 0.10), y = 0.02 + IsleScenery.noise(i, 23 + Int(side.yaw * 3)) * (b.h - 0.06); s.box(0.042, 0.016, 0.005, x, y, 0, paint.shade(i % 2 == 0 ? -0.14 : 0.14), bevel: 0) } } }
    }

    private static func phoneBox(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .single)
        let red = c.main, x: Float = -0.10, z: Float = -0.10
        s.box(0.35, 0.035, 0.35, x, 0.034, z, c.stone.shade(-0.2), bevel: 0.006)
        let b = s.block(0.28, 0.58, 0.28, x, 0.069, z, red, bevel: 0.006)
        for side in IsleSide.allCases {
            s.face(b, side) {
                s.box(0.215, 0.45, 0.010, 0, 0.055, 0, red.shade(-0.25), bevel: 0); s.box(0.195, 0.43, 0.014, 0, 0.065, 0, c.window.shade(0.15), bevel: 0)
                for i in 1..<6 { s.box(0.195, 0.009, 0.020, 0, 0.065 + Float(i) * 0.0717, 0, red, bevel: 0) }; for k in [Float(-0.060), 0.060] { s.box(0.009, 0.43, 0.020, k, 0.065, 0, red, bevel: 0) }
                s.box(0.20, 0.045, 0.014, 0, 0.525, 0, c.lit(c.second, day: 0.2), bevel: 0); for i in 0..<7 { s.box(0.014, 0.022, 0.018, -0.066 + Float(i) * 0.022, 0.536, 0, c.ink, bevel: 0) }
                if side == .front { s.box(0.010, 0.06, 0.030, 0.088, 0.24, 0, c.gold, bevel: 0) }
            }
        }
        s.box(0.32, 0.030, 0.32, x, b.top, z, red, bevel: 0.006); s.hip(0.29, 0.075, 0.29, x, b.top + 0.030, z, red.shade(0.06), topW: 0.55, topD: 0.55); s.at(x, b.top + 0.10, z + 0.082) { s.star(0.020, 0, -0.02, 0.010, c.gold, thick: 0.006) }
        gaslight(s, c, 0.30, -0.28, 0.54)
        // 郵筒與水窪
        s.cyl(0.062, 0.20, 0.28, 0.034, 0.10, red, seg: 16); s.cyl(0.068, 0.020, 0.28, 0.034, 0.10, c.ink, seg: 16); s.cyl(0.070, 0.016, 0.28, 0.232, 0.10, red.shade(-0.1), seg: 16); s.ball(0.062, 0.28, 0.246, 0.10, red, sy: 0.4, from: 0.5, to: 1, seg: 16); s.box(0.060, 0.010, 0.010, 0.28, 0.195, 0.160, c.ink, bevel: 0); s.box(0.040, 0.032, 0.008, 0.28, 0.125, 0.161, c.second, bevel: 0)
        s.ball(0.11, -0.10, 0.034, 0.28, c.water.shade(0.1), sy: 0.04, sz: 0.55, seg: 14); s.ball(0.07, 0.10, 0.034, 0.36, c.water.shade(0.1), sy: 0.04, sz: 0.6, seg: 12)
        s.bench(c, -0.30, 0.034, 0.34, yaw: 0.0, w: 0.20, c.accent.shade(-0.5))
    }

    private static func newsStand(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .single)
        let b = s.block(0.66, 0.44, 0.32, -0.02, 0.034, -0.16, c.main)
        s.face(b) {
            s.box(0.58, 0.26, 0.012, 0, 0.15, 0, c.ink, bevel: 0); s.box(0.56, 0.24, 0.016, 0, 0.16, 0, c.lit(IslePaint(0.98, 0.86, 0.62), day: 0.1), bevel: 0)
            s.box(0.66, 0.022, 0.15, 0, 0.145, 0.02, c.wood, bevel: 0.004)
            for i in 0..<6 { let x: Float = -0.25 + Float(i) * 0.10; for k in 0..<3 { s.box(0.082, 0.010, 0.10, x, 0.167 + Float(k) * 0.010, 0.038, k == 2 ? c.white : c.cream.shade(-0.1), bevel: 0) }; s.box(0.060, 0.003, 0.030, x, 0.197, 0.020, [c.accent, c.ink, c.main, c.ink, c.accent, c.ink][i], bevel: 0); s.box(0.060, 0.002, 0.008, x, 0.197, 0.055, c.stone, bevel: 0) }
            for r in 0..<2 { for i in 0..<7 { s.box(0.064, 0.086, 0.008, -0.24 + Float(i) * 0.080, 0.212 + Float(r) * 0.092, 0.010, [c.accent, c.gold.finished(.matte), IslePaint(0.40, 0.62, 0.82), c.white, c.pink, c.main.shade(0.3)][(i * 2 + r * 3) % 6], bevel: 0) } }
            s.sign(0, 0.408, 0.60, 0.060, c.main.shade(-0.2), c.second, strokes: 6)
            for k in 0..<4 { s.box(0.13, 0.10, 0.008, -0.225 + Float(k) * 0.15, 0.022, 0, c.main.shade(0.14), bevel: 0) }
        }
        for side in [IsleSide.right, .left, .back] { s.face(b, side) { let n = side == .back ? 4 : 2; for k in 0..<n { s.box(0.11, 0.34, 0.010, b.width(side) * ((Float(k) + 0.5) / Float(n) - 0.5), 0.05, 0, c.main.shade(0.12), bevel: 0) } } }
        s.at(-0.02, 0, 0.0) { s.awning(0, 0.56, 0.74, 0.24, c.accent, c.second, drop: 0.09) }
        s.box(0.72, 0.03, 0.38, -0.02, b.top, -0.16, c.main.shade(-0.1), bevel: 0.006); s.curvedRoof(0.66, 0.34, 0.14, -0.02, b.top + 0.028, -0.18, c.main, lift: 0.02)
        // 立牌、報紙捆、街燈
        s.at(0.30, 0.034, 0.30, yaw: -0.25) { s.at(0, 0, 0.02, pitch: -0.16) { s.box(0.14, 0.20, 0.010, 0, 0, 0, c.ink, bevel: 0); s.sign(0, 0.02, 0.12, 0.16, c.second, c.accent, out: 0, strokes: 3) }; s.at(0, 0, -0.045, pitch: 0.16) { s.box(0.14, 0.20, 0.010, 0, 0, 0, c.ink, bevel: 0) } }
        for (x, z, n) in [(Float(-0.30), Float(0.20), 5), (-0.16, 0.26, 3)] { for k in 0..<n { s.box(0.11, 0.016, 0.085, x, 0.034 + Float(k) * 0.016, z, k % 2 == 0 ? c.white : c.cream, bevel: 0) }; s.box(0.114, Float(n) * 0.016 + 0.003, 0.008, x, 0.034, z, c.accent, bevel: 0) }
        gaslight(s, c, 0.39, -0.02, 0.46); s.at(0.06, 0.034, 0.34, yaw: 0.2) { s.cone(0.034, 0.026, 0.11, 0, 0, 0, c.ink, seg: 9); s.ball(0.028, 0, 0.135, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.cyl(0.040, 0.008, 0, 0.150, 0, c.ink, seg: 12); s.cyl(0.027, 0.034, 0, 0.155, 0, c.ink, seg: 11); s.box(0.07, 0.05, 0.006, 0, 0.060, 0.044, c.white, bevel: 0) }
    }

    private static func shopFront(_ s: IsleSculptor, _ c: IslePalette, _ b: IsleBlock, _ paint: IslePaint, _ trim: IslePaint, door x: Float) {
        s.face(b) {
            s.box(b.w + 0.015, 0.30, 0.030, 0, 0, 0, paint, bevel: 0)
            s.box(b.w + 0.035, 0.022, 0.060, 0, 0.300, 0, trim, bevel: 0.003)
            let w = b.w * 0.56, wx = -x * 0.52
            s.box(w, 0.17, 0.036, wx, 0.060, 0, trim, bevel: 0); s.box(w - 0.02, 0.15, 0.042, wx, 0.070, 0, c.window, bevel: 0)
            for i in 1..<4 { s.box(0.007, 0.15, 0.047, wx + w * (Float(i) / 4 - 0.5), 0.070, 0, trim, bevel: 0) }
            s.at(0, 0, 0.014) { s.door(c, x, 0.125, 0.215, trim.shade(-0.1)) }
        }
    }

    private static func umbrellaShop(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .single)
        let b = s.block(0.60, 0.70, 0.48, -0.03, 0.034, -0.14, IslePaint(0.70, 0.44, 0.36))
        bricks(s, b, IslePaint(0.70, 0.44, 0.36)); shopFront(s, c, b, c.main, c.second, door: 0.19)
        s.face(b) { s.at(0, 0, 0.018) { s.sign(-0.02, 0.238, 0.44, 0.050, c.main.shade(-0.2), c.second, strokes: 6) }; for x in [Float(-0.16), 0.16] { s.window(c, x, 0.42, 0.13, 0.18, .cross) }
            // 伸出的大傘招牌
            s.rod(V3(0, 0.37, 0), V3(0, 0.37, 0.15), 0.008, c.ink) }
        s.windows(b, c, cols: 2, rows: 2, w: 0.11, h: 0.16, base: 0.10, step: 0.31, .cross, sides: [.right, .left, .back])
        s.at(-0.03, 0.404, 0.25) { s.cyl(0.005, 0.17, 0, -0.155, 0, c.wood, seg: 5); s.parasol(0, 0.0, 0, 0.115, 0.055, c.accent, c.second, seg: 8) }
        s.gableRoof(b, 0.22, c.slate, wall: IslePaint(0.70, 0.44, 0.36), over: 0.05, ribs: 7); s.chimney(0.16, 0.80, -0.24, c.brick, h: 0.20)
        // 傘桶與晾開的傘
        s.cyl(0.046, 0.11, -0.28, 0.034, 0.20, c.wood, seg: 11); for i in 0..<4 { let a = Float(i) * 1.57, p = [c.accent, c.second, c.ink, IslePaint(0.40, 0.66, 0.62)][i]; s.rod(V3(-0.28 + cos(a) * 0.018, 0.06, 0.20 + sin(a) * 0.018), V3(-0.28 + cos(a) * 0.045, 0.235, 0.20 + sin(a) * 0.045), 0.011, p); s.ball(0.010, -0.28 + cos(a) * 0.048, 0.245, 0.20 + sin(a) * 0.048, c.wood, seg: 5) }
        for (x, z, r, p) in [(Float(0.06), Float(0.33), Float(0.115), IslePaint(0.40, 0.66, 0.62)), (-0.16, 0.37, 0.085, c.second), (0.28, 0.30, 0.095, c.accent)] { s.cyl(0.004, 0.075, x, 0.034, z, c.ink, seg: 4); s.parasol(x, 0.085, z, r, r * 0.45, p, p.shade(0.25), seg: 8) }
        gaslight(s, c, 0.38, -0.30, 0.44)
    }

    private static func teaParlour(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .single)
        let b = s.block(0.62, 0.66, 0.46, -0.02, 0.034, -0.16, c.second)
        shopFront(s, c, b, c.main, c.second, door: 0.20)
        s.face(b) { s.at(0, 0, 0.018) { s.sign(-0.02, 0.238, 0.46, 0.050, c.main.shade(-0.3), c.second, strokes: 6) }; s.at(0, 0.008, 0.024) { s.awning(-0.05, 0.335, 0.46, 0.13, c.accent, c.second, drop: 0.045) }
            // 凸窗
            s.box(0.24, 0.20, 0.075, 0, 0.400, 0.030, c.main, bevel: 0.004); s.box(0.20, 0.145, 0.082, 0, 0.430, 0.030, c.window, bevel: 0); for x in [Float(-0.034), 0.034] { s.box(0.008, 0.145, 0.087, x, 0.430, 0.030, c.main, bevel: 0) }; s.hip(0.26, 0.035, 0.09, 0, 0.600, 0.030, c.accent, topW: 0.7, topD: 0.3)
            for x in [Float(-0.22), 0.22] { s.window(c, x, 0.42, 0.09, 0.14, .cross, frame: c.main) } }
        s.windows(b, c, cols: 2, rows: 2, w: 0.11, h: 0.14, base: 0.12, step: 0.30, .cross, sides: [.right, .left, .back], frame: c.main)
        s.hipRoof(b, 0.15, c.main.shade(-0.35), over: 0.04, top: 0.5)
        // 屋頂茶壺
        s.at(-0.02, b.top + 0.145, -0.16) { let pot = c.accent.finished(.gloss); s.ball(0.112, 0, 0.100, 0, pot, sy: 0.86, seg: 18); s.cyl(0.060, 0.016, 0, 0, 0, pot, seg: 16); s.ball(0.066, 0, 0.180, 0, pot.shade(0.12), sy: 0.5, seg: 14); s.ball(0.020, 0, 0.222, 0, c.gold, seg: 8); s.rod(V3(0.09, 0.08, 0), V3(0.17, 0.165, 0), 0.022, pot); s.at(-0.115, 0.105, 0) { s.ring(0.050, 0.013, 0, 0, 0, pot, seg: 14) }; s.ring(0.108, 0.006, 0, 0.120, 0, c.second, flat: true, seg: 22); s.smoke(0.18, 0.24, 0) }
        s.table(c, -0.18, 0.034, 0.26, c.white, r: 0.060); s.cyl(0.020, 0.010, -0.19, 0.112, 0.25, c.accent, seg: 9); s.ball(0.020, -0.155, 0.125, 0.275, c.white, seg: 8)
        for (x, z) in [(Float(0.10), Float(0.20)), (0.30, 0.20)] { s.pot(c, x, 0.034, z, 1.4, c.accent) }
        s.table(c, 0.26, 0.034, 0.36, c.white, r: 0.045); gaslight(s, c, -0.39, -0.36, 0.44)
    }

    private static func brickTerrace(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .duo)
        s.box(1.92, 0.030, 0.28, 0, 0.034, 0.18, c.stone.shade(0.1), bevel: 0.004)
        let doors = [c.accent, c.vermilion, IslePaint(0.30, 0.58, 0.46), IslePaint(0.95, 0.76, 0.34)]
        let all = s.block(1.84, 0.62, 0.52, 0, 0.034, -0.17, c.main)
        bricks(s, all, c.main)
        for i in 0..<4 {
            let x: Float = -0.69 + Float(i) * 0.46
            s.face(all) {
                if i > 0 { s.box(0.016, 0.62, 0.014, x - 0.23, 0, 0, c.main.shade(-0.2), bevel: 0) }
                // 一樓凸窗
                s.box(0.20, 0.25, 0.090, x - 0.085, 0, 0.035, c.second, bevel: 0.004); s.box(0.16, 0.14, 0.097, x - 0.085, 0.08, 0.035, c.window, bevel: 0); for k in [Float(-0.028), 0.028] { s.box(0.007, 0.14, 0.102, x - 0.085 + k, 0.08, 0.035, c.second, bevel: 0) }; s.hip(0.22, 0.040, 0.10, x - 0.085, 0.25, 0.035, c.slate, topW: 0.8, topD: 0.2)
                s.box(0.135, 0.265, 0.020, x + 0.110, 0, 0, c.second, bevel: 0); s.at(0, 0, 0.006) { s.door(c, x + 0.110, 0.095, 0.20, doors[i]) }; s.box(0.095, 0.030, 0.026, x + 0.110, 0.222, 0, c.window, bevel: 0); s.box(0.16, 0.016, 0.05, x + 0.110, 0.265, 0.01, c.second, bevel: 0)
                for k in [Float(-0.11), 0.11] { s.window(c, x + k, 0.37, 0.095, 0.16, .cross, frame: c.second); s.box(0.12, 0.020, 0.020, x + k, 0.545, 0, c.second, bevel: 0) }
            }
            s.chimney(x + 0.23 - (i == 3 ? 0.08 : 0), 0.80, -0.17, c.main.shade(-0.06), h: 0.20, smoking: i % 2 == 0); for k in [Float(-0.02), 0.02] { s.cyl(0.011, 0.045, x + 0.23 - (i == 3 ? 0.08 : 0) + k, 1.0, -0.17, c.soil.shade(0.3), seg: 7) }
        }
        s.windows(all, c, cols: 8, rows: 2, w: 0.10, h: 0.14, base: 0.10, step: 0.27, .cross, sides: [.back]); s.windows(all, c, cols: 2, rows: 2, w: 0.10, h: 0.14, base: 0.10, step: 0.27, .cross, sides: [.right, .left])
        s.gableRoof(all, 0.24, c.slate, wall: c.main, over: 0.035, ribs: 16)
        for i in 0..<4 { let x: Float = -0.69 + Float(i) * 0.46; s.at(x, 0.70, 0.035) { s.box(0.12, 0.10, 0.12, 0, 0, 0, c.second, bevel: 0.003); s.at(0, 0, 0.06) { s.window(c, 0, 0.018, 0.075, 0.07) }; s.gable(0.15, 0.06, 0.16, 0, 0.10, 0, c.slate.shade(0.1), wall: c.second, alongZ: true) } }
        for i in 0..<4 { let x: Float = -0.69 + Float(i) * 0.46; s.fence(V3(x - 0.20, 0.064, 0.30), V3(x + 0.04, 0.064, 0.30), 6, c.ink, h: 0.07, rails: 1); s.bush(c, x - 0.12, 0.064, 0.24, 0.035, flower: i % 2 == 0 ? c.pink : nil) }
        gaslight(s, c, -0.86, 0.40, 0.36); gaslight(s, c, 0.24, 0.40, 0.36); s.cyl(0.05, 0.005, 0.60, 0.034, 0.40, c.water, seg: 12)
    }

    private static func doubleDecker(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, IslePaint(0.38, 0.40, 0.46))
        s.box(1.92, 0.030, 0.20, 0, 0.034, -0.36, c.stone, bevel: 0.004); for i in 0..<6 { s.box(0.18, 0.004, 0.022, -0.80 + Float(i) * 0.32, 0.034, 0.38, c.white, bevel: 0) }
        let x: Float = -0.10, z: Float = 0.07
        for dx in [Float(-0.40), 0.40] { for side in [Float(-1), 1] { let wz = z + side * 0.150; s.disc(0.088, 0.045, x + dx, 0.122, side > 0 ? wz : wz - 0.045, c.ink, seg: 18); s.disc(0.050, 0.051, x + dx, 0.122, side > 0 ? wz : wz - 0.051, c.stone, seg: 14); s.disc(0.020, 0.057, x + dx, 0.122, side > 0 ? wz : wz - 0.057, c.main, seg: 10) } }
        let low = s.block(1.26, 0.31, 0.37, x, 0.085, z, c.main, bevel: 0.018), up = s.block(1.26, 0.29, 0.37, x, low.top, z, c.main, bevel: 0.022)
        s.box(1.265, 0.034, 0.376, x, low.top - 0.017, z, c.second, bevel: 0.004)
        for side in [IsleSide.front, .back] {
            s.face(low, side) { for i in 0..<5 { s.window(c, -0.46 + Float(i) * 0.20, 0.125, 0.165, 0.13, .plain, frame: c.main.shade(-0.25)) }; if side == .front { s.box(0.13, 0.25, 0.012, 0.54, 0.0, 0, c.ink, bevel: 0); s.box(0.10, 0.22, 0.016, 0.54, 0.02, 0, c.window, bevel: 0) }; s.sign(-0.16, 0.022, 0.52, 0.070, c.accent, c.ink, strokes: 7) }
            s.face(up, side) { for i in 0..<6 { s.window(c, -0.50 + Float(i) * 0.20, 0.095, 0.165, 0.13, .plain, frame: c.main.shade(-0.25)) } }
        }
        s.face(low, .right) { s.box(0.31, 0.15, 0.012, 0, 0.115, 0, c.ink, bevel: 0); s.box(0.29, 0.13, 0.016, 0, 0.125, 0, c.window, bevel: 0); s.box(0.20, 0.060, 0.014, 0, 0.030, 0, c.ink, bevel: 0); for k in [Float(-0.14), 0.14] { s.ball(0.022, k, 0.062, 0.004, c.bulb, sz: 0.5, seg: 9) }; s.box(0.34, 0.030, 0.030, 0, -0.005, 0, c.stone, bevel: 0.004) }
        s.face(up, .right) { s.box(0.33, 0.16, 0.012, 0, 0.08, 0, c.ink, bevel: 0); for k in [Float(-0.08), 0.08] { s.box(0.145, 0.14, 0.016, k, 0.09, 0, c.window, bevel: 0) }; s.at(0, 0, 0.004) { s.sign(0, 0.010, 0.22, 0.055, c.ink, c.lit(c.accent, day: 0.3), strokes: 4) } }
        s.face(up, .left) { s.window(c, 0, 0.09, 0.27, 0.13, .plain, frame: c.main.shade(-0.25)) }; s.face(low, .left) { s.window(c, -0.04, 0.12, 0.20, 0.13, .plain, frame: c.main.shade(-0.25)); for k in [Float(-0.14), 0.14] { s.box(0.03, 0.04, 0.012, k, 0.05, 0, c.vermilion, bevel: 0) } }
        s.box(1.20, 0.022, 0.32, x, up.top, z, c.second, bevel: 0.008)
        // 站牌與候車
        s.cyl(0.010, 0.42, 0.76, 0.064, -0.34, c.ink, seg: 7); s.at(0.76, 0.50, -0.34, yaw: 0.5) { s.disc(0.060, 0.020, 0, 0, -0.010, c.main, seg: 18); s.disc(0.040, 0.026, 0, 0, -0.013, c.second, seg: 16); s.box(0.14, 0.022, 0.030, 0, -0.011, 0, c.accent, bevel: 0) }
        for (px, pz, p) in [(Float(0.64), Float(-0.34), IslePaint(0.36, 0.48, 0.66)), (0.54, -0.35, c.ink)] { s.at(px, 0.064, pz) { s.cone(0.032, 0.024, 0.10, 0, 0, 0, p, seg: 9); s.ball(0.026, 0, 0.122, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.cyl(0.003, 0.16, 0.035, 0.04, 0, c.ink, seg: 4); s.parasol(0.035, 0.175, 0, 0.085, 0.042, p.shade(0.15), p.shade(0.35)) } }
        gaslight(s, c, 0.86, 0.40, 0.44); gaslight(s, c, -0.86, -0.38, 0.44)
    }

    private static func detectiveFlat(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .single)
        let base = s.block(0.58, 0.28, 0.50, -0.02, 0.034, -0.14, c.second), b = s.block(0.58, 0.74, 0.50, -0.02, base.top, -0.14, c.main)
        for side in IsleSide.allCases { s.face(base, side) { for i in 0..<4 { s.box(base.width(side) + 0.004, 0.006, 0.006, 0, 0.05 + Float(i) * 0.06, 0, c.second.shade(-0.16), bevel: 0) } } }
        bricks(s, b, c.main)
        s.face(base) { s.box(0.19, 0.265, 0.040, 0.14, 0, 0, c.white, bevel: 0.004); s.at(0, 0, 0.018) { s.door(c, 0.14, 0.12, 0.20, c.accent) }; s.disc(0.060, 0.046, 0.14, 0.205, -0.002, c.window, seg: 14); s.window(c, -0.13, 0.08, 0.18, 0.15, .cross, frame: c.white); s.at(0.14, 0.175, 0.040) { for (k, dx) in [Float(-0.022), 0, 0.022].enumerated() { s.box(k == 1 ? 0.012 : 0.010, 0.024, 0.006, dx, 0, 0, c.gold, bevel: 0) } } }
        s.face(b) { for r in 0..<3 { for x in [Float(-0.14), 0.14] { let y: Float = 0.045 + Float(r) * 0.235; if r == 0 && x < 0 { s.box(0.16, 0.18, 0.016, x, y, 0, c.white, bevel: 0); s.box(0.135, 0.155, 0.022, x, y + 0.012, 0, c.lit(IslePaint(1, 0.80, 0.46), day: 0.25), bevel: 0)
            // 窗裡拉小提琴的側影
            s.ball(0.019, x - 0.01, y + 0.115, 0.012, c.ink, sz: 0.3, seg: 8); s.box(0.050, 0.075, 0.024, x - 0.012, y + 0.012, 0, c.ink, bevel: 0); s.rod(V3(x + 0.005, y + 0.088, 0.014), V3(x + 0.052, y + 0.100, 0.014), 0.007, c.ink, seg: 4) } else { s.window(c, x, y, 0.13, 0.165, .cross, frame: c.white) }; s.box(0.18, 0.020, 0.030, x, y + 0.190, 0, c.second, bevel: 0) } }
            s.balcony(c, 0, 0.0, 0.50, 0.060, c.ink, floor: c.stone) }
        s.windows(b, c, cols: 2, rows: 3, w: 0.11, h: 0.16, base: 0.045, step: 0.235, .cross, sides: [.right, .left, .back], frame: c.white)
        s.box(0.64, 0.030, 0.56, -0.02, b.top, -0.14, c.second, bevel: 0.005); let attic = IsleBlock(w: 0.56, h: 0, d: 0.48, x: -0.02, y: b.top + 0.03, z: -0.14); s.hipRoof(attic, 0.17, c.slate, over: 0.01, top: 0.55)
        for x in [Float(-0.13), 0.10] { s.at(x, b.top + 0.045, 0.045) { s.box(0.10, 0.095, 0.10, 0, 0, 0, c.white, bevel: 0.003); s.at(0, 0, 0.05) { s.window(c, 0, 0.018, 0.060, 0.060) }; s.gable(0.125, 0.05, 0.13, 0, 0.095, 0, c.slate.shade(0.1), wall: c.white, alongZ: true) } }
        for x in [Float(-0.20), 0.16] { s.chimney(x, b.top + 0.10, -0.24, c.brick, h: 0.18, smoking: x < 0) }
        s.face(b, .right) { s.rod(V3(0.14, 0.04, 0), V3(0.14, 0.04, 0.12), 0.007, c.ink); s.at(0.14, -0.10, 0.085, yaw: .pi / 2) { s.ring(0.036, 0.008, 0, 0.070, 0, c.gold, seg: 16); s.rod(V3(0.024, 0.044, 0), V3(0.052, 0.008, 0), 0.008, c.gold, seg: 5) ; s.rod(V3(0, 0.108, 0), V3(0, 0.14, 0), 0.003, c.ink, seg: 4) } }
        gaslight(s, c, -0.37, 0.28, 0.46); s.fence(V3(-0.30, 0.034, 0.20), V3(0.02, 0.034, 0.20), 7, c.ink, h: 0.09, rails: 1)
        s.at(0.30, 0.034, 0.32, yaw: 0.2) { s.cone(0.044, 0.028, 0.13, 0, 0, 0, IslePaint(0.60, 0.46, 0.32), seg: 9); s.ball(0.030, 0, 0.155, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.033, 0, 0.167, 0, IslePaint(0.52, 0.40, 0.30), sy: 0.8, seg: 9); s.ball(0.022, 0, 0.170, 0.026, IslePaint(0.46, 0.34, 0.26), sy: 0.3, seg: 7); s.ring(0.022, 0.005, 0.060, 0.105, 0.03, c.gold, seg: 12); s.rod(V3(0.03, 0.09, 0), V3(0.055, 0.085, 0.03), 0.009, IslePaint(0.60, 0.46, 0.32)) }
    }

    private static func velvetTheatre(_ s: IsleSculptor, _ c: IslePalette) {
        cobble(s, c, .square)
        let hall = s.block(1.50, 0.74, 1.20, 0, 0.034, -0.28, c.main)
        s.windows(hall, c, cols: 5, rows: 1, w: 0.12, h: 0.26, base: 0.28, .arch, sides: [.right, .left, .back], frame: c.second)
        for side in [IsleSide.right, .left, .back] { s.face(hall, side) { s.box(hall.width(side) + 0.02, 0.06, 0.020, 0, 0, 0, c.main.shade(-0.14), bevel: 0); s.box(hall.width(side) + 0.02, 0.030, 0.026, 0, 0.62, 0, c.main.shade(0.2), bevel: 0) } }
        s.parapet(hall, c.main.shade(0.1), floor: c.slate, h: 0.05)
        let fly = s.block(0.90, 0.30, 0.50, 0, hall.top, -0.56, c.main.shade(-0.06)); s.hipRoof(fly, 0.16, c.second, over: 0.04, top: 0.5)
        // 圓頂
        s.cyl(0.25, 0.09, 0, hall.top, 0.06, c.main, seg: 24); s.ball(0.245, 0, hall.top + 0.09, 0.06, c.second.finished(.gloss), sy: 0.85, from: 0.5, to: 1, seg: 24); for i in 0..<8 { let a = Float(i) * .pi / 4; for k in 0..<5 { let u0 = Float(k) / 5 * .pi / 2, u1 = Float(k + 1) / 5 * .pi / 2; s.rod(V3(cos(a) * cos(u0) * 0.247, hall.top + 0.09 + sin(u0) * 0.210, 0.06 + sin(a) * cos(u0) * 0.247), V3(cos(a) * cos(u1) * 0.247, hall.top + 0.09 + sin(u1) * 0.210, 0.06 + sin(a) * cos(u1) * 0.247), 0.006, c.gold, seg: 4) } }; s.cyl(0.022, 0.06, 0, hall.top + 0.295, 0.06, c.gold, seg: 8); s.ball(0.024, 0, hall.top + 0.37, 0.06, c.gold, seg: 8)
        // 門廊柱列
        s.box(1.26, 0.050, 0.34, 0, 0.034, 0.46, c.stone.shade(0.15), bevel: 0.004); s.steps(0, 0.63, 1.10, 0.05, 2, c.stone.shade(0.1), run: 0.05, y: 0.034)
        for i in 0..<6 { let x: Float = -0.55 + Float(i) * 0.22; s.box(0.085, 0.022, 0.085, x, 0.084, 0.55, c.main.shade(0.1), bevel: 0.003); s.cone(0.034, 0.029, 0.40, x, 0.106, 0.55, c.main.shade(0.12), seg: 12); s.cone(0.030, 0.044, 0.024, x, 0.504, 0.55, c.gold, seg: 10); s.box(0.090, 0.018, 0.090, x, 0.526, 0.55, c.main.shade(0.1), bevel: 0.002) }
        s.box(1.26, 0.070, 0.30, 0, 0.544, 0.46, c.main.shade(0.06), bevel: 0.004); s.at(0, 0.548, 0.612) { s.sign(0, 0, 0.70, 0.060, c.second, c.gold, strokes: 9) }
        s.at(0, 0.614, 0.46) { s.prism([(-0.15, 0), (0.15, 0), (0.15, 0.016), (-0.15, 0.016)], from: -0.65, to: 0.65, c.main.shade(0.1)); s.polygon([V3(-0.62, 0.016, 0.135), V3(0.62, 0.016, 0.135), V3(0, 0.22, 0.135)], c.main.shade(-0.06)); for k in [Float(-1), 1] { let a = V3(k * 0.66, 0.010, 0), b = V3(0, 0.235, 0); for z in [Float(-0.15), 0.15] { s.rod(a + V3(0, 0.01, z), b + V3(0, 0.0, z), 0.018, c.main.shade(0.16), seg: 5) }; let up = [a + V3(0, 0.022, 0.15), b + V3(0, 0.012, 0.15), b + V3(0, 0.012, -0.15), a + V3(0, 0.022, -0.15)]; s.polygon(k > 0 ? up : up.reversed(), c.second) }
            s.at(0, 0.085, 0.140) { s.ball(0.042, -0.040, 0.004, 0, c.gold, sy: 1.2, sz: 0.35, seg: 12); s.ball(0.042, 0.040, -0.010, 0, c.white, sy: 1.2, sz: 0.35, seg: 12); for (mx, my) in [(Float(-0.040), Float(0.004)), (0.040, -0.010)] { for e in [Float(-1), 1] { s.ball(0.007, mx + e * 0.015, my + 0.014, 0.014, c.ink, seg: 5) } } } }
        s.face(hall) { for i in 0..<3 { let x: Float = -0.33 + Float(i) * 0.33; s.box(0.20, 0.32, 0.016, x, 0.05, 0, c.gold, bevel: 0); s.box(0.17, 0.30, 0.022, x, 0.05, 0, c.second, bevel: 0); s.box(0.15, 0.12, 0.028, x, 0.20, 0, c.window, bevel: 0); s.box(0.006, 0.30, 0.032, x, 0.05, 0, c.gold, bevel: 0) }
            for x in [Float(-0.66), 0.66] { s.box(0.13, 0.26, 0.016, x, 0.14, 0, c.gold, bevel: 0); s.box(0.11, 0.24, 0.022, x, 0.15, 0, x < 0 ? c.second : IslePaint(0.28, 0.40, 0.62), bevel: 0); s.star(0.034, x, 0.30, 0.014, c.gold, thick: 0.006); s.box(0.07, 0.010, 0.026, x, 0.20, 0, c.white, bevel: 0) } }
        s.box(0.28, 0.006, 0.22, 0, 0.036, 0.86, c.second, bevel: 0)
        for x in [Float(-0.16), 0.16] { for z in [Float(0.78), 0.92] { s.cyl(0.009, 0.10, x, 0.034, z, c.gold, seg: 6); s.ball(0.013, x, 0.142, z, c.gold, seg: 7) }; s.rod(V3(x, 0.12, 0.78), V3(x, 0.095, 0.85), 0.007, c.second); s.rod(V3(x, 0.095, 0.85), V3(x, 0.12, 0.92), 0.007, c.second) }
        for x in [Float(-0.82), 0.82] { gaslight(s, c, x, 0.84, 0.44); s.bush(c, x, 0.034, 0.62, 0.065) }
        for (x, z) in [(Float(-0.60), Float(0.80)), (0.52, 0.84)] { s.at(x, 0.034, z, yaw: 0.5) { s.cone(0.045, 0.022, 0.11, 0, 0, 0, x < 0 ? c.ink : IslePaint(0.52, 0.36, 0.62), seg: 9); s.ball(0.026, 0, 0.130, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); if x < 0 { s.cyl(0.036, 0.006, 0, 0.144, 0, c.ink, seg: 11); s.cyl(0.024, 0.045, 0, 0.148, 0, c.ink, seg: 11) } else { s.ball(0.028, 0, 0.138, -0.006, c.darkWood, seg: 9); s.ball(0.014, 0, 0.168, -0.008, c.darkWood, seg: 7) } } }
    }

    private static func towerBridge(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.quad, c.stone)
        s.box(2.60, 0.012, 0.94, 0, 0.030, 0, c.deepWater, bevel: 0); for i in 0..<12 { s.box(0.12, 0.004, 0.014, -1.10 + Float(i) * 0.20, 0.042, -0.36 + Float((i * 5) % 7) * 0.12, c.white, bevel: 0) }
        let y: Float = 0.30, d: Float = 0.30, tx: Float = 0.66
        for side in [Float(-1), 1] {
            let x = side * tx
            s.plate([(x - 0.24, -0.20), (x, -0.40), (x + 0.24, -0.20), (x + 0.24, 0.20), (x, 0.40), (x - 0.24, 0.20)], 0.032, 0.16, c.main.shade(-0.14))
            // 塔：兩片牆夾著車道
            let legs: [Float] = [-0.185, 0.185]
            for z in legs { s.box(0.34, 0.36, 0.085, x, 0.19, z, c.main, bevel: 0.004) }
            let b = s.block(0.34, 0.50, 0.46, x, 0.55, 0, c.main)
            s.windows(b, c, cols: 2, rows: 2, w: 0.075, h: 0.13, base: 0.06, step: 0.22, .arch, frame: c.main.shade(0.3))
            for yy in [Float(0.55), 0.78, 1.02] { s.box(0.36, 0.022, 0.48, x, yy, 0, c.main.shade(0.25), bevel: 0.003) }
            for (dx, dz) in [(Float(-0.165), Float(-0.225)), (0.165, -0.225), (-0.165, 0.225), (0.165, 0.225)] { s.cyl(0.038, 0.94, x + dx, 0.19, dz, c.main.shade(0.08), seg: 8); s.cone(0.050, 0.002, 0.17, x + dx, 1.13, dz, c.second, seg: 8); s.ball(0.010, x + dx, 1.305, dz, c.gold, seg: 5) }
            s.hip(0.30, 0.30, 0.42, x, 1.045, 0, c.slate, topW: 0.18, topD: 0.34); s.cyl(0.006, 0.13, x, 1.34, 0, c.gold, seg: 5); s.ball(0.014, x, 1.475, 0, c.gold, seg: 6)
            for xs in [Float(-1), 1] { s.at(x + xs * 0.165, 0.19, 0, yaw: .pi / 2) { s.archway(0.27, 0.22, 0.03, 0.02, c.main.shade(0.25), seg: 10) } }
            // 引橋與懸索
            let end = side * 1.92
            s.box(abs(end - x) - 0.10, 0.040, d, (x + end) / 2 + side * 0.06, y, 0, c.second, bevel: 0.003); s.box(abs(end - x) - 0.10, 0.006, d - 0.06, (x + end) / 2 + side * 0.06, y + 0.040, 0, IslePaint(0.38, 0.40, 0.46), bevel: 0)
            for z in [Float(-0.14), 0.14] {
                var last = V3(x + side * 0.17, 0.98, z)
                for i in 1...9 { let t = Float(i) / 9, px = x + side * (0.17 + t * 0.98), py = 0.98 - 0.60 * (1 - (1 - t) * (1 - t)); let p = V3(px, py, z); s.rod(last, p, 0.012, c.second, seg: 5); if i < 9 { s.rod(p, V3(px, y + 0.03, z), 0.005, c.second.shade(0.3), seg: 4) }; last = p }
                s.box(0.06, 0.14, 0.05, side * 1.84, y + 0.03, z, c.main, bevel: 0.004)
            }
            // 岸邊橋台
            s.box(0.56, 0.27, 0.42, side * 1.68, 0.034, 0, c.main.shade(-0.06), bevel: 0.004); for z in [Float(1), -1] { s.at(side * 1.68, 0.034, z * 0.205, yaw: z > 0 ? 0 : .pi) { s.archway(0.20, 0.08, 0.03, 0.03, c.main.shade(0.2), seg: 9); s.box(0.20, 0.08, 0.016, 0, 0, 0, c.ink, bevel: 0); s.disc(0.10, 0.016, 0, 0.08, -0.008, c.ink, seg: 16) } }
            // 中央張開的橋面
            s.at(side * 0.48, y + 0.02, 0, roll: side * -0.42) { s.box(0.48, 0.040, d, -side * 0.24, -0.02, 0, c.second, bevel: 0.003); s.box(0.46, 0.006, d - 0.06, -side * 0.24, 0.020, 0, IslePaint(0.38, 0.40, 0.46), bevel: 0); for z in [Float(-0.14), 0.14] { s.box(0.46, 0.030, 0.012, -side * 0.24, 0.02, z, c.white, bevel: 0) }; for i in 0..<3 { s.box(0.07, 0.008, 0.012, -side * (0.10 + Float(i) * 0.14), 0.020, 0, c.white, bevel: 0) } }
            s.box(0.18, 0.040, d, side * 0.56, y, 0, c.second, bevel: 0.003)
        }
        // 高空走道
        for z in [Float(-0.13), 0.13] { s.box(1.02, 0.070, 0.075, 0, 0.86, z, c.second, bevel: 0.003); for i in 0..<10 { s.box(0.070, 0.045, 0.080, -0.45 + Float(i) * 0.10, 0.873, z, c.window, bevel: 0) }; s.box(1.02, 0.014, 0.090, 0, 0.93, z, c.white, bevel: 0) }
        // 通過的帆船
        s.at(0, 0.030, 0.06, yaw: .pi / 2) { s.hull(0.50, 0.15, 0.10, c.ink, deck: c.wood.shade(0.2), stern: 0.7, stripe: c.accent); s.cyl(0.007, 0.34, 0.02, 0.10, 0, c.wood, seg: 5); let m: [V3] = [V3(0.035, 0.14, 0), V3(0.035, 0.42, 0), V3(0.20, 0.15, 0)], n: [V3] = [V3(0.008, 0.14, 0), V3(-0.17, 0.15, 0), V3(0.008, 0.40, 0)]; for t in [m, n] { s.polygon(t, c.white); s.polygon(t.reversed(), c.white) }; s.box(0.10, 0.05, 0.08, -0.12, 0.10, 0, c.white, bevel: 0.006) }
        s.beacon(0.66, 1.475, 0)
        for (x, z) in [(Float(-1.80), Float(0.38)), (1.80, 0.38), (-1.44, 0.40), (1.44, -0.40)] { gaslight(s, c, x, z, 0.30) }
        s.tree(c, -1.82, 0.034, -0.36, 0.8); s.tree(c, 1.84, 0.034, -0.36, 0.8); s.tree(c, -1.46, 0.034, -0.38, 0.6)
    }

    private static func steamViaduct(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.grass)
        s.box(0.42, 0.010, 0.94, 0.48, 0.030, 0, c.water, bevel: 0); for i in 0..<6 { s.ball(0.045, i % 2 == 0 ? 0.25 : 0.71, 0.040, -0.40 + Float(i / 2) * 0.38, c.stone.shade(Float(i % 3) * 0.08 - 0.08), sy: 0.7, seg: 8) }
        let z: Float = -0.06, d: Float = 0.30, n = 5, span: Float = 0.42, pier: Float = 0.136, legs: Float = 0.26
        for i in 0...n { let x: Float = -1.39 + Float(i) * 0.556; s.box(pier, legs + 0.02, d, x, 0.032, z, c.main, bevel: 0); s.box(pier + 0.035, 0.05, d + 0.035, x, 0.032, z, c.stone.shade(-0.1), bevel: 0.004); s.box(pier + 0.03, 0.022, d + 0.03, x, legs + 0.02, z, c.stone, bevel: 0.002) }
        let top: Float = 0.032 + legs + span / 2 + 0.06
        for i in 0..<n {
            let x: Float = -1.39 + (Float(i) + 0.5) * 0.556, r = span / 2, y0: Float = 0.032 + legs
            for k in 0..<8 { let a0 = Float(k) / 8 * .pi, a1 = Float(k + 1) / 8 * .pi, p0 = V3(x + cos(a0) * r, y0 + sin(a0) * r, 0), p1 = V3(x + cos(a1) * r, y0 + sin(a1) * r, 0)
                for side in [Float(1), -1] { let f = V3(0, 0, z + side * d / 2), q = [p0 + f, V3(p0.x, top, 0) + f, V3(p1.x, top, 0) + f, p1 + f]; s.polygon(side > 0 ? q : q.reversed(), c.main.shade(Float(k % 2) * 0.05 - 0.03)) }
                let f = V3(0, 0, z + d / 2), b = V3(0, 0, z - d / 2); s.polygon([p0 + b, p0 + f, p1 + f, p1 + b], c.main.shade(-0.2)) }
            s.at(x, y0, z + d / 2) { s.archway(span - 0.01, 0, 0.032, 0.012, c.stone.shade(0.05), seg: 12) }; s.at(x, y0, z - d / 2) { s.archway(span - 0.01, 0, 0.032, 0.012, c.stone.shade(0.05), seg: 12) }
        }
        for i in 0...n { let x: Float = -1.39 + Float(i) * 0.556; s.box(pier, top - 0.032 - legs, d, x, 0.032 + legs, z, c.main, bevel: 0) }
        s.box(2.88, 0.030, d + 0.07, 0, top, z, c.stone, bevel: 0.003); for side in [Float(-1), 1] { s.box(2.86, 0.050, 0.022, 0, top + 0.03, z + side * (d / 2 + 0.022), c.main.shade(0.06), bevel: 0); s.box(2.88, 0.012, 0.034, 0, top + 0.08, z + side * (d / 2 + 0.022), c.stone.shade(0.1), bevel: 0) }
        let ry = top + 0.03
        for i in 0..<26 { s.box(0.038, 0.010, 0.22, -1.40 + Float(i) * 0.112, ry, z, c.darkWood, bevel: 0) }; for k in [Float(-0.065), 0.065] { s.box(2.86, 0.016, 0.014, 0, ry + 0.010, z + k, c.steel, bevel: 0) }
        // 火車（往右）
        let w = ry + 0.026
        func wheels(_ xs: [Float], _ r: Float) { for x in xs { for side in [Float(-1), 1] { s.disc(r, 0.016, x, w + r, z + side * 0.078 + (side > 0 ? 0 : -0.016), c.vermilion, seg: 12) } } }
        wheels([0.56, 0.67, 0.78], 0.048); wheels([0.91, 0.98], 0.030); s.box(0.64, 0.030, 0.15, 0.74, w + 0.045, z, c.ink, bevel: 0.003)
        s.rod(V3(0.60, w + 0.155, z), V3(1.02, w + 0.155, z), 0.075, c.second, seg: 16); for x in [Float(0.70), 0.82, 0.94] { s.at(x, w + 0.155, z, yaw: .pi / 2) { s.disc(0.0775, 0.010, 0, 0, -0.005, c.gold, seg: 16) } }; s.at(1.02, w + 0.155, z, yaw: .pi / 2) { s.disc(0.068, 0.012, 0, 0, 0, c.ink, seg: 16); s.disc(0.020, 0.030, 0, 0.0, 0, c.bulb, seg: 10) }
        s.cone(0.022, 0.032, 0.09, 0.95, w + 0.22, z, c.ink, seg: 10); s.ball(0.032, 0.80, w + 0.225, z, c.gold, from: 0.5, to: 1, seg: 10); s.smoke(0.95, w + 0.36, z); s.smoke(0.86, w + 0.46, z)
        let cab = s.block(0.17, 0.21, 0.17, 0.53, w + 0.06, z, c.second); s.windows(cab, c, cols: 1, w: 0.085, h: 0.07, base: 0.11, .plain, sides: [.front, .back], frame: c.gold); s.box(0.22, 0.016, 0.21, 0.53, cab.top, z, c.ink, bevel: 0.004)
        for (i, x) in [Float(0.14), -0.38, -0.90].enumerated() { wheels([x - 0.16, x + 0.16], 0.030); let car = s.block(0.46, 0.17, 0.17, x, w + 0.045, z, i == 2 ? c.second : IslePaint(0.62, 0.20, 0.24)); for side in [IsleSide.front, .back] { s.face(car, side) { s.box(0.46, 0.012, 0.005, 0, 0.045, 0, c.gold, bevel: 0); for k in 0..<4 { s.window(c, -0.165 + Float(k) * 0.11, 0.07, 0.075, 0.070, .plain, frame: c.cream) } } }; s.prism([(z - 0.098, car.top), (z + 0.098, car.top), (z + 0.066, car.top + 0.034), (z - 0.066, car.top + 0.034)], from: x - 0.24, to: x + 0.24, c.cream); s.box(0.06, 0.016, 0.03, x + 0.26, w + 0.05, z, c.ink, bevel: 0) }
        s.box(0.06, 0.016, 0.03, 0.40, w + 0.05, z, c.ink, bevel: 0)
        // 橋下的樹與小屋
        let hut = s.block(0.22, 0.15, 0.17, -0.86, 0.034, 0.30, c.cream); s.face(hut) { s.door(c, -0.04, 0.06, 0.10, c.vermilion, step: false); s.window(c, 0.055, 0.05, 0.06, 0.05) }; s.windows(hut, c, cols: 1, w: 0.06, h: 0.05, base: 0.05, sides: [.right, .left, .back]); s.gableRoof(hut, 0.09, c.slate, wall: c.cream, over: 0.03, ribs: 5); s.chimney(-0.92, 0.22, 0.28, c.brick, h: 0.09)
        for (x, zz, k) in [(Float(-1.32), Float(0.32), Float(0.95)), (-0.50, 0.34, 0.75), (0.08, 0.34, 0.9), (1.02, 0.34, 0.8), (1.30, 0.30, 0.95), (-1.10, -0.38, 0.8), (-0.10, -0.38, 0.8), (1.16, -0.38, 0.7)] { s.tree(c, x, 0.034, zz, k) }
        for i in 0..<5 { s.ball(0.026, -0.72 + Float(i) * 0.05 * 2, 0.052, 0.42, c.white, sx: 1.2, seg: 7) }
    }
}
