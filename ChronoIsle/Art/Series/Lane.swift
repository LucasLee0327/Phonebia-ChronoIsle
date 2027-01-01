import Foundation

/// 巷口日常：騎樓、鐵皮棚、夜市燈泡與便利商店的光。
extension IsleSeriesArt {
    static let lane: [IsleSeriesArt] = [
        IsleSeriesArt(.lane, "corner_mart", "轉角便利商店", .ed1Common, .single, "#F8FAFC", "#F28B3C", "#3AA37A", "叮咚。凌晨三點也有人說歡迎光臨", cornerMart),
        IsleSeriesArt(.lane, "bubble_tea", "珍奶鋪", .ed1Common, .single, "#FFF1DC", "#8B5A3C", "#7CC6A4", "半糖少冰，是一種人生態度", bubbleTea),
        IsleSeriesArt(.lane, "breakfast_shop", "美而暖早餐店", .ed1Common, .single, "#FFE9A8", "#E5553D", "#4BA3C7", "老闆娘記得你的蛋餅要加辣", breakfastShop),
        IsleSeriesArt(.lane, "old_arcade", "騎樓老屋", .ed1Common, .single, "#D9805E", "#F3E3C3", "#3E7D72", "二樓鐵窗花，是阿公年輕時挑的", oldArcade),
        IsleSeriesArt(.lane, "fruit_stall", "水果攤", .ed1Common, .single, "#E5553D", "#FFF6E5", "#57A64A", "試吃一口，就很難只買一顆", fruitStall),
        IsleSeriesArt(.lane, "bus_shelter", "公車亭", .ed1Common, .duo, "#3E8ED0", "#F8FAFC", "#F2C14E", "還有兩分鐘，剛好看完一朵雲", busShelter),
        IsleSeriesArt(.lane, "night_market", "夜市一條街", .ed2Craft, .quad, "#E5484D", "#F2C14E", "#4BA3A0", "燈泡亮起來，肚子就餓了", nightMarket),
        IsleSeriesArt(.lane, "earth_shrine", "大樹下土地公廟", .ed2Craft, .single, "#D1462F", "#E8A23D", "#3E8E6E", "拜拜完，記得跟榕樹也說聲謝謝", earthShrine),
        IsleSeriesArt(.lane, "roof_garden", "頂樓加蓋花園", .ed2Craft, .single, "#DCD3C3", "#4BA3A0", "#E8674F", "整座城市最好的位子，在水塔旁邊", roofGarden),
        IsleSeriesArt(.lane, "old_cinema", "老戲院", .ed3Landmark, .square, "#E9D3A4", "#B23A3A", "#2F6F73", "手繪看板換了又換，位子還是原來的", oldCinema),
        IsleSeriesArt(.lane, "grand_temple", "大廟埕", .ed4Wonder, .block, "#C8402D", "#E89A35", "#2F8F7A", "屋脊上的龍，一直看著這條街長大", grandTemple),
    ]

    private static func folk(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ coat: IslePaint, _ k: Float = 1, hair: IslePaint = IslePaint(0.18, 0.15, 0.16)) {
        s.at(x, y, z) { s.cone(0.033 * k, 0.023 * k, 0.090 * k, 0, 0, 0, coat, seg: 9); s.ball(0.026 * k, 0, 0.112 * k, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.028 * k, 0, 0.120 * k, -0.005 * k, hair, sy: 0.85, seg: 9) }
    }

    private static func scooter(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ yaw: Float, _ paint: IslePaint) {
        s.at(x, 0.034, z, yaw: yaw) {
            for dx in [Float(-0.070), 0.075] { s.disc(0.028, 0.020, dx, 0.028, -0.010, c.ink, seg: 12); s.disc(0.014, 0.024, dx, 0.028, -0.012, c.steel, seg: 9) }
            s.box(0.105, 0.045, 0.040, -0.055, 0.036, 0, paint, bevel: 0.014); s.box(0.090, 0.016, 0.042, -0.050, 0.081, 0, c.ink, bevel: 0.006); s.box(0.060, 0.012, 0.036, 0.022, 0.030, 0, c.ink, bevel: 0.003)
            s.at(0.062, 0.030, 0, roll: 0.30) { s.box(0.018, 0.095, 0.044, 0, 0, 0, paint, bevel: 0.007); s.cyl(0.005, 0.045, 0, 0.09, 0, c.ink, seg: 5); s.rod(V3(-0.002, 0.130, -0.034), V3(-0.002, 0.130, 0.034), 0.006, c.ink); s.box(0.018, 0.022, 0.026, 0.006, 0.105, 0, c.white, bevel: 0.005) }
        }
    }

    private static func aircon(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float) {
        s.box(0.085, 0.060, 0.045, x, y, 0.018, c.white.shade(-0.06), bevel: 0.005); s.at(x - 0.012, y + 0.030, 0.0425) { s.disc(0.022, 0.003, 0, 0, 0, c.iron, seg: 12); s.disc(0.006, 0.006, 0, 0, 0, c.steel, seg: 6) }
    }

    private static func tank(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float = 1) {
        s.at(x, y, z) { for (a, b) in [(Float(-1), Float(-1)), (1, -1), (-1, 1), (1, 1)] { s.cyl(0.006 * k, 0.06 * k, a * 0.045 * k, 0, b * 0.045 * k, c.steel, seg: 4) }; s.cyl(0.072 * k, 0.15 * k, 0, 0.055 * k, 0, c.steel.finished(.metal), seg: 18); s.cone(0.072 * k, 0.018 * k, 0.030 * k, 0, 0.205 * k, 0, c.steel.shade(0.1), seg: 18); for i in 0..<2 { s.ring(0.0725 * k, 0.003 * k, 0, 0.100 * k + Float(i) * 0.055 * k, 0, c.steel.shade(-0.2), flat: true, seg: 18) } }
    }

    private static func cornerMart(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.12))
        let b = s.block(0.78, 0.40, 0.54, -0.02, 0.034, -0.14, c.main)
        s.face(b) { s.box(0.74, 0.245, 0.012, 0, 0.015, 0, c.steel, bevel: 0); s.box(0.71, 0.215, 0.016, 0, 0.032, 0, c.lit(IslePaint(0.86, 0.95, 0.97), day: 0.15), bevel: 0)
            for i in 0..<7 where i != 4 && i != 5 { for r in 0..<2 { s.box(0.078, 0.045, 0.019, -0.30 + Float(i) * 0.100, 0.055 + Float(r) * 0.070, 0, [c.second, c.accent, c.vermilion, c.gold, c.water][(i + r * 2) % 5].shade(0.15), bevel: 0) } }
            s.slidingDoor(c, 0.15, 0.17, 0.235, frame: c.steel) }
        s.face(b, .right) { s.box(0.46, 0.19, 0.012, 0, 0.045, 0, c.steel, bevel: 0); s.box(0.43, 0.165, 0.016, 0, 0.058, 0, c.lit(IslePaint(0.86, 0.95, 0.97), day: 0.15), bevel: 0); s.box(0.43, 0.05, 0.019, 0, 0.060, 0, c.white, bevel: 0); for i in 0..<3 { s.ball(0.020, -0.14 + Float(i) * 0.14, 0.130, 0.008, IslePaint(0.99, 0.86, 0.74), sz: 0.4, seg: 8); s.box(0.045, 0.030, 0.022, -0.14 + Float(i) * 0.14, 0.085, 0, [c.vermilion, c.accent, c.water][i], bevel: 0) } }
        s.windows(b, c, cols: 2, w: 0.11, h: 0.09, base: 0.16, .plain, sides: [.left, .back], frame: c.steel)
        // 三色招牌帶
        for side in IsleSide.allCases { s.face(b, side) { let w = b.width(side) + 0.04; s.box(w, 0.100, 0.036, 0, 0.295, 0, c.white, bevel: 0); for (k, p) in [c.second, c.vermilion, c.accent].enumerated() { s.box(w + 0.004, 0.020, 0.040, 0, 0.302 + Float(k) * 0.030, 0, c.lit(p, day: 0.25), bevel: 0) } } }
        s.face(b) { s.box(0.30, 0.10, 0.052, -0.18, 0.295, 0, c.white, bevel: 0.004); s.at(-0.18, 0, 0.026) { s.sign(0, 0.312, 0.24, 0.066, c.lit(c.white, day: 0.3), c.accent, out: 0, strokes: 3) } }
        s.box(0.80, 0.020, 0.56, -0.02, b.top, -0.14, c.stone, bevel: 0.003); s.box(0.14, 0.07, 0.10, 0.18, b.top + 0.02, -0.24, c.steel, bevel: 0.005); s.at(0.18, b.top + 0.09, -0.24) { s.cyl(0.036, 0.008, 0, 0, 0, c.iron, seg: 12) }
        // 直立招牌、長椅、機車、貓
        s.cyl(0.012, 0.62, 0.42, 0.034, 0.30, c.steel, seg: 7); s.box(0.13, 0.16, 0.05, 0.40, 0.56, 0.30, c.white, bevel: 0.010); for (k, p) in [c.second, c.vermilion, c.accent].enumerated() { s.box(0.132, 0.028, 0.054, 0.40, 0.580 + Float(k) * 0.040, 0.30, c.lit(p, day: 0.3), bevel: 0) }
        s.bench(c, -0.24, 0.034, 0.24, w: 0.18, c.wood); folk(s, -0.24, 0.095, 0.245, c.water, 0.9); scooter(s, c, 0.16, 0.34, 0.5, c.vermilion); scooter(s, c, -0.06, 0.38, 0.5, c.accent)
        s.box(0.055, 0.085, 0.050, -0.41, 0.034, 0.17, IslePaint(0.34, 0.56, 0.80), bevel: 0.006); s.box(0.055, 0.085, 0.050, -0.41, 0.034, 0.235, c.accent, bevel: 0.006)
    }

    private static func bubbleTea(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.15))
        let b = s.block(0.62, 0.40, 0.42, -0.06, 0.034, -0.20, c.main)
        s.face(b) { s.box(0.62, 0.13, 0.014, 0, 0, 0, c.accent, bevel: 0); for i in 0..<12 { s.box(0.004, 0.13, 0.018, -0.28 + Float(i) * 0.051, 0, 0, c.accent.shade(-0.15), bevel: 0) }; s.box(0.50, 0.18, 0.012, 0, 0.14, 0, c.ink, bevel: 0); s.box(0.48, 0.16, 0.014, 0, 0.15, 0, c.lit(IslePaint(1, 0.86, 0.62), day: 0.15), bevel: 0); s.box(0.56, 0.018, 0.085, 0, 0.130, 0.012, c.wood.shade(0.3), bevel: 0.003)
            for i in 0..<4 { let x: Float = -0.19 + Float(i) * 0.065; s.cone(0.015, 0.021, 0.050, x, 0.148, 0.030, [IslePaint(0.80, 0.56, 0.36), IslePaint(0.95, 0.72, 0.76), IslePaint(0.66, 0.80, 0.52), IslePaint(0.96, 0.80, 0.50)][i], seg: 10); s.cyl(0.0155, 0.012, x, 0.1482, 0.030, c.ink, seg: 10); s.cyl(0.022, 0.004, x, 0.198, 0.030, c.white, seg: 10); s.rod(V3(x, 0.19, 0.030), V3(x + 0.010, 0.235, 0.030), 0.003, c.vermilion, seg: 4) }
            s.ball(0.028, 0.14, 0.235, 0.012, IslePaint(0.99, 0.86, 0.74), sz: 0.5, seg: 9); s.box(0.07, 0.065, 0.022, 0.14, 0.150, 0, c.second, bevel: 0); s.box(0.062, 0.018, 0.026, 0.14, 0.252, 0, c.accent, bevel: 0.004)
            s.awning(0, 0.365, 0.62, 0.15, c.accent, c.white, drop: 0.055) }
        s.windows(b, c, cols: 1, w: 0.13, h: 0.14, base: 0.15, .round, sides: [.right, .left, .back], frame: c.second); s.parapet(b, c.second, floor: c.cream, h: 0.030)
        // 屋頂巨型珍奶
        let y = b.top + 0.02
        s.at(-0.06, y, -0.20) { let tea = IslePaint(0.86, 0.64, 0.44, finish: .gloss); s.cone(0.120, 0.165, 0.34, 0, 0, 0, tea, seg: 26); s.cone(0.1245, 0.1305, 0.045, 0, 0.0, 0, tea.shade(-0.06), seg: 26)
            for k in 0..<3 { let n = 14 - k; for i in 0..<n { let a = Float(i) / Float(n) * 2 * .pi + Float(k) * 0.2, r: Float = 0.119 + Float(k) * 0.0055; s.ball(0.021, cos(a) * r, 0.022 + Float(k) * 0.041, sin(a) * r, c.darkWood.shade(-0.35), seg: 7) } }
            s.cone(0.1485, 0.1695, 0.10, 0, 0.245, 0, c.cream, seg: 26); s.cyl(0.178, 0.022, 0, 0.340, 0, c.white.finished(.gloss), seg: 26); s.cone(0.16, 0.13, 0.016, 0, 0.362, 0, c.white, seg: 24); s.rod(V3(0.02, 0.36, 0), V3(0.085, 0.60, 0.0), 0.018, c.vermilion, seg: 10); for i in 0..<4 { let t = Float(i) / 4 + 0.1; s.rod(V3(0.02 + 0.065 * t, 0.36 + 0.24 * t, 0), V3(0.02 + 0.065 * (t + 0.10), 0.36 + 0.24 * (t + 0.10), 0), 0.0188, c.white, seg: 10) }
            // 杯身笑臉
            s.at(0, 0.18, 0.146, pitch: -0.13) { for e in [Float(-0.045), 0.045] { s.ball(0.013, e, 0.02, 0, c.ink, sz: 0.5, seg: 8); s.ball(0.015, e * 1.6, -0.004, -0.008, c.pink, sz: 0.4, seg: 8) }; s.box(0.030, 0.008, 0.008, 0, 0.0, 0, c.ink, bevel: 0.003) } }
        s.table(c, 0.34, 0.034, 0.16, c.white, r: 0.062, parasol: (c.accent, c.white)); s.table(c, -0.28, 0.034, 0.30, c.white, r: 0.055); folk(s, -0.06, 0.034, 0.24, c.vermilion); folk(s, 0.06, 0.034, 0.32, c.water, 0.85); s.pot(c, -0.42, 0.034, 0.06, 1.5); s.pot(c, 0.33, 0.034, -0.16, 1.5, c.pink)
    }

    private static func breakfastShop(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.1))
        let b = s.block(0.76, 0.66, 0.40, 0, 0.034, -0.22, c.cream)
        s.face(b) { s.box(0.70, 0.27, 0.010, 0, 0, 0, c.iron.shade(-0.2), bevel: 0); s.box(0.66, 0.12, 0.014, 0, 0.14, 0, c.lit(IslePaint(1, 0.88, 0.66), day: 0.1), bevel: 0)
            s.box(0.74, 0.080, 0.045, 0, 0.275, 0, c.second, bevel: 0.004); s.at(0, 0, 0.0225) { s.sign(0, 0.284, 0.62, 0.060, c.second, c.lit(c.main, day: 0.3), out: 0, strokes: 6) }
            for x in [Float(-0.19), 0.19] { s.window(c, x, 0.42, 0.20, 0.15, .cross, frame: c.white); for k in 0..<6 { s.box(0.005, 0.18, 0.006, x - 0.10 + Float(k) * 0.040, 0.405, 0.040, c.accent, bevel: 0) }; for h in [Float(0.405), 0.495, 0.580] { s.box(0.21, 0.005, 0.040, x, h, 0.022, c.accent, bevel: 0) } } }
        s.face(b, .right) { s.window(c, 0, 0.40, 0.14, 0.14, .cross, frame: c.white); aircon(s, c, -0.05, 0.29); s.window(c, 0.02, 0.10, 0.16, 0.12, .plain, frame: c.white) }; s.windows(b, c, cols: 2, rows: 2, w: 0.14, h: 0.13, base: 0.12, step: 0.28, .cross, sides: [.left, .back], frame: c.white)
        s.parapet(b, c.cream.shade(-0.08), floor: c.stone, h: 0.05); tank(s, c, 0.22, b.top + 0.02, -0.28)
        // 鐵皮屋頂
        s.at(-0.14, b.top + 0.02, -0.24) { for (x, z) in [(Float(-0.15), Float(-0.10)), (0.15, -0.10), (-0.15, 0.10), (0.15, 0.10)] { s.cyl(0.006, 0.13, x, 0, z, c.steel, seg: 4) }; s.at(0, 0.13, 0, pitch: 0.16) { s.box(0.38, 0.010, 0.28, 0, 0, 0, c.accent, bevel: 0); for i in 0..<10 { s.box(0.012, 0.018, 0.28, -0.17 + Float(i) * 0.038, 0, 0, c.accent.shade(0.15), bevel: 0) } } }
        // 煎台攤車
        s.at(-0.14, 0.034, 0.10) { s.box(0.44, 0.15, 0.17, 0, 0.0, 0, c.steel.finished(.metal), bevel: 0.005); s.box(0.42, 0.10, 0.008, 0, 0.025, 0.084, c.main, bevel: 0); s.at(0, 0.030, 0.088) { s.sign(0, 0, 0.34, 0.09, c.main, c.second, out: 0, strokes: 4) }; s.box(0.26, 0.010, 0.13, -0.07, 0.150, 0, c.ink, bevel: 0)
            for (x, z) in [(Float(-0.14), Float(-0.02)), (-0.06, 0.03)] { s.cyl(0.032, 0.005, x, 0.160, z, c.white, seg: 12); s.ball(0.013, x, 0.166, z, c.gold.finished(.gloss), sy: 0.6, seg: 8) }; s.at(0.01, 0.160, -0.02, yaw: 0.5) { s.box(0.075, 0.013, 0.030, 0, 0, 0, IslePaint(0.94, 0.78, 0.44), bevel: 0.005) }
            for i in 0..<3 { s.cyl(0.012, 0.038, 0.12 + Float(i) * 0.033, 0.150, 0.03, [c.vermilion, c.darkWood, c.gold.finished(.matte)][i], seg: 8); s.cone(0.010, 0.003, 0.016, 0.12 + Float(i) * 0.033, 0.188, 0.03, c.white, seg: 7) }; s.cyl(0.036, 0.05, 0.15, 0.150, -0.045, c.steel, seg: 12); s.smoke(-0.08, 0.24, 0) }
        folk(s, -0.16, 0.034, -0.005, c.vermilion, 1.25, hair: c.ink)
        for (x, z) in [(Float(0.25), Float(0.14)), (0.20, 0.36)] { s.box(0.13, 0.010, 0.10, x, 0.105, z, c.white, bevel: 0.002); s.cyl(0.008, 0.07, x, 0.034, z, c.steel, seg: 5); for k in [Float(-0.095), 0.095] { s.cyl(0.024, 0.045, x + k, 0.034, z, c.vermilion, seg: 10) }; s.cyl(0.012, 0.022, x - 0.02, 0.115, z, c.accent, seg: 8) }; folk(s, 0.345, 0.079, 0.14, c.water, 0.85)
        scooter(s, c, -0.22, 0.37, 0.05, IslePaint(0.95, 0.95, 0.96)); s.pot(c, 0.42, 0.034, 0.02, 1.3)
    }

    private static func oldArcade(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.05))
        let w: Float = 0.72
        let back = s.block(w, 0.34, 0.42, 0, 0.034, -0.24, c.main), upper = s.block(w, 0.34, 0.66, 0, 0.374, -0.12, c.main)
        s.box(w + 0.02, 0.026, 0.70, 0, 0.362, -0.12, c.second, bevel: 0.003); s.box(w, 0.012, 0.28, 0, 0.034, 0.10, c.vermilion.shade(0.25), bevel: 0)
        for x in [Float(-0.325), 0, 0.325] { s.box(0.070, 0.32, 0.070, x, 0.042, 0.175, c.main.shade(-0.06), bevel: 0.004); s.box(0.084, 0.030, 0.084, x, 0.042, 0.175, c.second, bevel: 0.003); s.box(0.084, 0.022, 0.084, x, 0.335, 0.175, c.second, bevel: 0.003) }
        s.face(back) { s.slidingDoor(c, -0.17, 0.20, 0.25, frame: c.accent); s.box(0.25, 0.25, 0.012, 0.17, 0, 0, c.darkWood, bevel: 0); for i in 0..<6 { s.box(0.24, 0.006, 0.016, 0.17, 0.03 + Float(i) * 0.04, 0, c.wood, bevel: 0) } }
        s.face(upper) { for x in [Float(-0.22), 0, 0.22] { s.window(c, x, 0.10, 0.14, 0.17, .arch, frame: c.second); s.box(0.17, 0.016, 0.022, x, 0.082, 0, c.second, bevel: 0) }; for x in [Float(-0.335), -0.11, 0.11, 0.335] { s.box(0.032, 0.33, 0.018, x, 0, 0, c.second, bevel: 0) }
            // 鐵窗花
            for x in [Float(-0.22), 0.22] { for k in 0..<5 { s.box(0.004, 0.105, 0.005, x - 0.060 + Float(k) * 0.030, 0.090, 0.034, c.accent, bevel: 0) }; for h in [Float(0.090), 0.190] { s.box(0.130, 0.005, 0.032, x, h, 0.020, c.accent, bevel: 0) }; s.ring(0.020, 0.0035, x, 0.140, 0.037, c.accent, seg: 12) } }
        s.face(upper, .right) { s.window(c, 0.14, 0.11, 0.12, 0.14, .cross, frame: c.accent); aircon(s, c, -0.10, 0.10) }; s.windows(upper, c, cols: 2, w: 0.13, h: 0.14, base: 0.11, .cross, sides: [.left, .back], frame: c.accent); s.windows(back, c, cols: 1, w: 0.13, h: 0.13, base: 0.11, .cross, sides: [.left, .right, .back], frame: c.accent)
        // 巴洛克山牆
        let y = upper.top; s.box(w + 0.03, 0.030, 0.69, 0, y, -0.12, c.second, bevel: 0.004); s.at(0, y + 0.030, 0.195) { s.box(w, 0.055, 0.035, 0, 0, 0, c.main, bevel: 0); s.box(w + 0.01, 0.014, 0.045, 0, 0.055, 0, c.second, bevel: 0); s.box(0.32, 0.075, 0.035, 0, 0.065, 0, c.main, bevel: 0); s.disc(0.100, 0.035, 0, 0.135, -0.0175, c.main, seg: 24); s.ring(0.100, 0.010, 0, 0.135, 0.016, c.second, seg: 26); s.at(0, 0.095, 0.018) { s.sign(0, 0, 0.13, 0.065, c.second, c.vermilion, out: 0, strokes: 2) }; for x in [Float(-0.33), -0.19, 0.19, 0.33] { s.box(0.036, 0.055, 0.045, x, 0.065, 0, c.second, bevel: 0.003); s.ball(0.022, x, 0.135, 0, c.second, seg: 9) } }
        s.box(w - 0.04, 0.012, 0.60, 0, y + 0.028, -0.14, c.vermilion.shade(-0.2), bevel: 0); tank(s, c, 0.20, y + 0.035, -0.28, 0.9); for (x, k) in [(Float(-0.24), Float(1.5)), (-0.10, 1.2)] { s.pot(c, x, y + 0.038, -0.02, k) }
        // 直招牌、燈籠、機車、老人與棋盤
        s.face(upper, .right) { s.at(0.31, 0.02, 0) { s.box(0.014, 0.014, 0.05, 0, 0.24, 0.02, c.iron, bevel: 0) } }; s.box(0.10, 0.25, 0.026, 0.425, 0.42, 0.185, c.accent, bevel: 0.004); for yaw in [Float(0), .pi] { s.at(0.425, 0.44, 0.185, yaw: yaw) { s.at(0, 0, 0.013) { for k in 0..<3 { s.sign(0, Float(k) * 0.070, 0.070, 0.066, c.accent, c.lit(c.main.shade(0.7), day: 0.3), out: 0, strokes: 1) } } } }
        for x in [Float(-0.165), 0.165] { s.chochin(c, x, 0.27, 0.16, 0.032, c.vermilion); s.cyl(0.002, 0.06, x, 0.30, 0.16, c.ink, seg: 3) }
        s.table(c, 0.16, 0.046, 0.06, c.wood, r: 0.045); folk(s, 0.09, 0.046, 0.05, c.water, 0.85, hair: c.white); folk(s, 0.24, 0.046, 0.07, c.cream, 0.85, hair: c.white); scooter(s, c, -0.10, 0.36, 0.0, c.water); s.pot(c, -0.40, 0.034, 0.30, 1.6, c.pink); s.pot(c, 0.40, 0.034, 0.36, 1.3)
    }

    private static func fruitStall(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.1))
        for (x, z) in [(Float(-0.36), Float(-0.34)), (0.36, -0.34), (-0.36, 0.12), (0.36, 0.12)] { s.cyl(0.012, z < 0 ? 0.60 : 0.52, x, 0.034, z, c.steel, seg: 7) }
        s.at(0, 0.56, -0.08, pitch: 0.16) { let n = 10; for i in 0..<n { s.box(0.088, 0.014, 0.62, -0.396 + Float(i) * 0.088, 0, 0, i % 2 == 0 ? c.main : c.second, bevel: 0); s.box(0.088, 0.055, 0.010, -0.396 + Float(i) * 0.088, -0.050, 0.307, i % 2 == 0 ? c.main : c.second, bevel: 0) } }
        s.box(0.74, 0.40, 0.014, 0, 0.034, -0.34, c.accent, bevel: 0); s.at(0, 0.455, 0.14) { s.box(0.56, 0.006, 0.006, 0, 0.055, -0.02, c.steel, bevel: 0) }
        // 階梯式貨架
        let fruits: [(IslePaint, Float)] = [(IslePaint(0.96, 0.60, 0.20), 0.024), (IslePaint(0.88, 0.25, 0.24), 0.024), (IslePaint(0.62, 0.80, 0.34), 0.024), (IslePaint(0.98, 0.82, 0.32), 0.024), (IslePaint(0.64, 0.34, 0.60), 0.019), (IslePaint(0.98, 0.72, 0.62), 0.026)]
        for r in 0..<3 { let y: Float = 0.20 - Float(r) * 0.065, z: Float = -0.20 + Float(r) * 0.150; s.box(0.74, y - 0.0, 0.145, 0, 0.034, z, c.wood.shade(Float(r) * 0.08 + 0.1), bevel: 0.002)
            for k in 0..<4 { let f = fruits[(k * 2 + r * 3 + k / 3) % 6], cx: Float = -0.275 + Float(k) * 0.183; s.box(0.165, 0.030, 0.130, cx, 0.034 + y, z, c.wood.shade(0.45), bevel: 0); s.box(0.150, 0.008, 0.115, cx, 0.060 + y, z, c.accent.shade(0.2), bevel: 0)
                for i in 0..<3 { for j in 0..<2 { s.ball(f.1, cx - 0.050 + Float(i) * 0.050, 0.078 + y, z - 0.026 + Float(j) * 0.052, f.0.finished(.gloss), seg: 9) } }; for i in 0..<2 { s.ball(f.1, cx - 0.025 + Float(i) * 0.050, 0.112 + y, z, f.0.finished(.gloss), seg: 9) }
                if k % 2 == 0 { s.box(0.05, 0.036, 0.004, cx + 0.04, 0.068 + y, z + 0.068, c.white, bevel: 0); s.box(0.034, 0.008, 0.006, cx + 0.04, 0.084 + y, z + 0.068, c.main, bevel: 0) } } }
        // 西瓜與鳳梨
        for (x, z, r) in [(Float(-0.34), Float(0.34), Float(0.075)), (-0.19, 0.36, 0.065), (-0.27, 0.25, 0.060)] { s.ball(r, x, 0.030 + r * 0.95, z, c.accent.shade(-0.15).finished(.gloss), seg: 14); for i in 0..<6 { s.at(x, 0.030 + r * 0.95, z, yaw: Float(i) * .pi / 6) { s.ring(r * 0.995, 0.004, 0, 0, 0, c.accent.shade(-0.5), seg: 18) } } }
        s.at(-0.06, 0.034, 0.36, yaw: 0.3) { s.prism([(-0.05, 0), (0.05, 0), (0.05, 0.02), (-0.05, 0.075)], from: -0.045, to: 0.045, c.main.finished(.gloss)); s.box(0.096, 0.012, 0.104, 0, -0.001, 0, c.accent, bevel: 0) }
        for (x, z) in [(Float(0.10), Float(0.35)), (0.19, 0.33)] { s.ball(0.034, x, 0.082, z, c.gold.finished(.matte), sy: 1.4, seg: 9); for i in 0..<5 { let a = Float(i) * 1.2566; s.rod(V3(x, 0.120, z), V3(x + cos(a) * 0.030, 0.180, z + sin(a) * 0.030), 0.008, c.leaf, seg: 4) } }
        // 香蕉吊掛、燈泡、磅秤、老闆
        for x in [Float(-0.20), 0.02, 0.24] { s.cyl(0.0025, 0.05, x, 0.470, 0.12, c.ink, seg: 3); for k in 0..<4 { let a = Float(k - 1) * 0.35 - 0.17; s.rod(V3(x, 0.475, 0.12), V3(x + sin(a) * 0.05, 0.425, 0.135), 0.011, c.gold.finished(.matte), seg: 6) } }; s.bulbs(V3(-0.36, 0.52, 0.10), V3(0.36, 0.52, 0.10), 6, [c.bulb], sag: 0.02)
        folk(s, 0.39, 0.034, 0.24, c.accent, 1.3); s.box(0.10, 0.06, 0.08, 0.33, 0.034, 0.36, c.water, bevel: 0.005); s.box(0.10, 0.008, 0.10, 0.33, 0.100, 0.36, c.steel, bevel: 0.002); s.cyl(0.010, 0.01, 0.33, 0.092, 0.36, c.steel, seg: 6)
    }

    private static func busShelter(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, IslePaint(0.44, 0.46, 0.51))
        s.box(1.96, 0.028, 0.50, 0, 0.032, -0.23, c.stone.shade(0.12), bevel: 0.002); s.box(1.96, 0.004, 0.020, 0, 0.060, 0.005, c.accent.finished(.matte), bevel: 0); for i in 0..<5 { s.box(0.22, 0.004, 0.018, -0.78 + Float(i) * 0.39, 0.034, 0.465, c.white, bevel: 0) }
        // 候車亭
        for x in [Float(-0.78), -0.16] { s.cyl(0.014, 0.44, x, 0.060, -0.38, c.steel, seg: 8); s.rod(V3(x, 0.44, -0.38), V3(x, 0.505, -0.16), 0.010, c.steel) }; s.at(-0.47, 0.50, -0.25, pitch: -0.10) { s.box(0.76, 0.022, 0.40, 0, 0, 0, c.main, bevel: 0.006); s.box(0.72, 0.006, 0.36, 0, 0.022, 0, c.main.shade(0.2), bevel: 0) }; s.box(0.60, 0.30, 0.008, -0.47, 0.13, -0.385, c.glass.faded(0.45), bevel: 0); s.box(0.62, 0.014, 0.014, -0.47, 0.43, -0.385, c.steel, bevel: 0); s.box(0.62, 0.014, 0.014, -0.47, 0.122, -0.385, c.steel, bevel: 0)
        s.box(0.42, 0.018, 0.10, -0.54, 0.145, -0.30, c.wood.shade(0.2), bevel: 0.004); for x in [Float(-0.70), -0.38] { s.box(0.018, 0.09, 0.08, x, 0.060, -0.30, c.steel, bevel: 0) }; folk(s, -0.62, 0.160, -0.30, c.vermilion, 0.95); folk(s, -0.48, 0.160, -0.30, IslePaint(0.54, 0.42, 0.68), 0.95, hair: c.white); folk(s, -0.28, 0.060, -0.10, c.accent.finished(.matte), 1.05); s.box(0.15, 0.31, 0.026, -0.205, 0.060, -0.30, c.white, bevel: 0.004); s.at(-0.205, 0.165, -0.286) { s.box(0.125, 0.19, 0.004, 0, 0, 0, c.lit(c.pink, day: 0.2), bevel: 0); s.sign(0, 0.10, 0.10, 0.06, c.pink, c.white, out: 0.003, strokes: 2); s.ball(0.030, 0, 0.05, 0.004, c.accent, sz: 0.2, seg: 9) }
        // 站牌
        s.cyl(0.012, 0.60, 0.02, 0.060, -0.10, c.steel, seg: 7); for yaw in [Float(0), .pi] { s.at(0.02, 0.60, -0.10, yaw: yaw) { s.disc(0.070, 0.014, 0, 0, 0, c.main, seg: 20); s.disc(0.052, 0.018, 0, 0, 0, c.white, seg: 18); s.box(0.050, 0.030, 0.021, 0, -0.012, 0, c.main, bevel: 0) } }; s.box(0.10, 0.15, 0.020, 0.02, 0.36, -0.10, c.white, bevel: 0); for r in 0..<5 { s.box(0.07, 0.007, 0.024, 0.02, 0.385 + Float(r) * 0.022, -0.10, c.ink.shade(0.3), bevel: 0) }
        // 公車
        s.at(0.36, 0.030, 0.235) { let l: Float = 0.96
            for dx in [Float(-0.29), 0.27] { for side in [Float(-1), 1] { s.disc(0.062, 0.030, dx, 0.062, side > 0 ? 0.100 : -0.130, c.ink, seg: 16); s.disc(0.032, 0.035, dx, 0.062, side > 0 ? 0.100 : -0.135, c.steel, seg: 12) } }
            s.box(l, 0.155, 0.245, 0, 0.050, 0, c.main, bevel: 0.020); s.box(l + 0.003, 0.035, 0.248, 0, 0.140, 0, c.accent.finished(.matte), bevel: 0); s.box(l, 0.190, 0.245, 0, 0.190, 0, c.white, bevel: 0.028)
            for side in [Float(1), -1] { s.at(0, 0, 0, yaw: side > 0 ? 0 : .pi) { s.at(0, 0, 0.1215) { for i in 0..<7 { s.box(0.108, 0.110, 0.006, -0.380 + Float(i) * 0.122, 0.225, 0, c.ink, bevel: 0); s.box(0.096, 0.098, 0.010, -0.380 + Float(i) * 0.122, 0.231, 0, c.window, bevel: 0) } } } }
            s.at(0, 0, -0.1215, yaw: .pi) { for x in [Float(-0.40), 0.03] { s.box(0.12, 0.27, 0.014, x, 0.070, 0, c.ink, bevel: 0); for k in [Float(-0.028), 0.028] { s.box(0.050, 0.25, 0.018, x + k, 0.078, 0, c.window, bevel: 0) } } }
            s.at(l / 2, 0, 0, yaw: .pi / 2) { s.box(0.21, 0.135, 0.008, 0, 0.190, 0, c.window, bevel: 0); s.box(0.20, 0.040, 0.012, 0, 0.332, 0, c.ink, bevel: 0); s.sign(0, 0.336, 0.15, 0.030, c.ink, c.lit(IslePaint(1, 0.70, 0.25), day: 0.6), out: 0.008, strokes: 4); for k in [Float(-0.085), 0.085] { s.disc(0.020, 0.010, k, 0.105, 0, c.bulb, seg: 12) }; s.box(0.23, 0.028, 0.020, 0, 0.050, 0, c.steel, bevel: 0.004) }; s.at(-l / 2, 0, 0, yaw: -.pi / 2) { s.box(0.19, 0.10, 0.008, 0, 0.220, 0, c.window, bevel: 0); for k in [Float(-0.09), 0.09] { s.box(0.022, 0.05, 0.010, k, 0.090, 0, c.vermilion, bevel: 0) } }
            s.box(0.26, 0.030, 0.17, -0.20, 0.378, 0, c.white.shade(-0.1), bevel: 0.006) }
        s.tree(c, 0.54, 0.060, -0.34, 0.95); s.box(0.15, 0.010, 0.15, 0.54, 0.058, -0.34, c.soil, bevel: 0); s.tree(c, 0.85, 0.060, -0.35, 0.72); s.lamp(c, 0.30, 0.060, -0.16, h: 0.40)
    }

    private static func nightMarket(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.quad, IslePaint(0.50, 0.47, 0.50)); s.box(3.90, 0.004, 0.34, 0, 0.034, 0.18, IslePaint(0.60, 0.56, 0.58), bevel: 0)
        let tones = [c.main, c.accent, c.second.finished(.matte), IslePaint(0.50, 0.40, 0.68), IslePaint(0.95, 0.56, 0.40), IslePaint(0.34, 0.56, 0.80)]
        for i in 0..<6 { let x: Float = -1.56 + Float(i) * 0.62, tone = tones[i], alt = c.white
            s.at(x, 0.034, -0.20) {
                // 攤車
                s.box(0.48, 0.16, 0.20, 0, 0.0, 0.06, c.wood.shade(0.2), bevel: 0.003); s.box(0.49, 0.10, 0.008, 0, 0.040, 0.160, tone, bevel: 0); s.at(0, 0.046, 0.164) { s.sign(0, 0, 0.38, 0.086, tone, c.cream, out: 0, strokes: 3 + i % 2) }; s.box(0.51, 0.014, 0.23, 0, 0.16, 0.06, c.steel, bevel: 0.002)
                for (px, pz) in [(Float(-0.245), Float(-0.05)), (0.245, -0.05), (-0.245, 0.16), (0.245, 0.16)] { s.cyl(0.008, 0.44, px, 0, pz, c.steel, seg: 5) }
                if i % 3 == 1 { s.at(0, 0.44, 0.055) { s.hip(0.60, 0.13, 0.38, 0, 0, 0, tone, topW: 0.06, topD: 0.04); for k in 0..<7 { s.box(0.60 / 7, 0.045, 0.008, -0.257 + Float(k) * 0.0857, -0.045, 0.186, k % 2 == 0 ? tone : alt, bevel: 0) } } }
                else { s.at(0, 0.455, 0.05, pitch: 0.18) { for k in 0..<8 { s.box(0.0725, 0.012, 0.36, -0.254 + Float(k) * 0.0725, 0, 0, k % 2 == 0 ? tone : alt, bevel: 0); s.box(0.0725, 0.045, 0.008, -0.254 + Float(k) * 0.0725, -0.042, 0.177, k % 2 == 0 ? tone : alt, bevel: 0) } } }
                s.box(0.34, 0.085, 0.022, 0, 0.53, -0.03, c.ink, bevel: 0.004); s.at(0, 0.538, -0.019) { s.sign(0, 0, 0.30, 0.068, c.ink, c.lit(tone.shade(0.4), day: 0.4), out: 0, strokes: 3) }; for k in [Float(-0.12), 0.12] { s.cyl(0.006, 0.10, k, 0.44, -0.03, c.steel, seg: 4) }
                s.ball(0.016, 0.15, 0.40, 0.13, c.bulb, seg: 7); s.cyl(0.002, 0.05, 0.15, 0.405, 0.13, c.ink, seg: 3); s.ball(0.016, -0.15, 0.40, 0.13, c.bulb, seg: 7); s.cyl(0.002, 0.05, -0.15, 0.405, 0.13, c.ink, seg: 3)
                folk(s, 0.02, 0.0, -0.085, tones[(i + 2) % 6], 1.9)
                // 商品
                let top: Float = 0.174
                switch i {
                case 0: for k in 0..<7 { s.rod(V3(-0.19 + Float(k) * 0.05, top + 0.006, 0.02), V3(-0.19 + Float(k) * 0.05, top + 0.006, 0.13), 0.003, c.wood, seg: 4); for j in 0..<3 { s.ball(0.013, -0.19 + Float(k) * 0.05, top + 0.012, 0.03 + Float(j) * 0.026, IslePaint(0.62, 0.34, 0.20), seg: 6) } }; s.smoke(0, 0.30, 0.06)
                case 1: for k in 0..<4 { let p = [c.vermilion, c.gold.finished(.matte), c.accent, c.pink][k]; s.cone(0.026, 0.030, 0.085, -0.15 + Float(k) * 0.10, top, 0.08, IslePaint(0.90, 0.95, 0.97, finish: .gloss), seg: 11); s.cyl(0.0305, 0.045, -0.15 + Float(k) * 0.10, top + 0.006, 0.08, p, seg: 11) }
                case 2: s.cyl(0.085, 0.035, -0.10, top, 0.06, c.iron, seg: 18); s.cyl(0.075, 0.004, -0.10, top + 0.034, 0.06, c.gold.finished(.matte), seg: 16); for k in 0..<5 { s.ball(0.014, -0.15 + Float(k) * 0.025, top + 0.040, 0.05 + Float(k % 2) * 0.03, c.vermilion, sy: 0.5, seg: 6) }; for k in 0..<3 { s.cyl(0.032, 0.014, 0.12, top + Float(k) * 0.014, 0.06, c.white, seg: 12) }; s.smoke(-0.10, 0.32, 0.06)
                case 3: for k in 0..<3 { s.ball(0.045, -0.14 + Float(k) * 0.14, top + 0.17, 0.10, [c.pink, IslePaint(0.72, 0.84, 0.96), c.white][k], sy: 1.1, seg: 10); s.rod(V3(-0.14 + Float(k) * 0.14, top, 0.10), V3(-0.14 + Float(k) * 0.14, top + 0.15, 0.10), 0.004, c.wood, seg: 4) }; s.cyl(0.07, 0.05, 0, top, 0.02, c.steel, seg: 16)
                case 4: for k in 0..<5 { for j in 0..<2 { s.ball(0.022, -0.16 + Float(k) * 0.08, top + 0.014, 0.03 + Float(j) * 0.07, IslePaint(0.96, 0.76, 0.42), sy: 0.8, seg: 8) } }; s.smoke(0.08, 0.30, 0.06)
                default: for k in 0..<4 { s.at(-0.16 + Float(k) * 0.105, top + 0.06, 0.06, yaw: 0.2) { s.box(0.065, 0.085, 0.05, 0, -0.06, 0, [c.vermilion, c.second.finished(.matte), c.accent, c.pink][k], bevel: 0.016); s.ball(0.032, 0, 0.045, 0, [c.white, c.pink, IslePaint(0.72, 0.84, 0.96), c.cream][k], seg: 9); for e in [Float(-0.020), 0.020] { s.ball(0.012, e, 0.074, 0, [c.white, c.pink, IslePaint(0.72, 0.84, 0.96), c.cream][k], seg: 6) } } }
                }
            } }
        // 入口牌樓
        for z in [Float(-0.06), 0.42] { s.cyl(0.022, 0.72, 1.90, 0.034, z, c.main, seg: 10) }; s.box(0.050, 0.15, 0.60, 1.90, 0.68, 0.18, c.main, bevel: 0.006); for yaw in [Float(1), -1] { s.at(1.90 + yaw * 0.025, 0.695, 0.18, yaw: yaw * .pi / 2) { s.sign(0, 0, 0.48, 0.115, c.main, c.lit(c.second, day: 0.4), out: 0, strokes: 4) } }; s.at(1.90, 0.83, 0.18, yaw: .pi / 2) { s.gable(0.66, 0.07, 0.12, 0, 0, 0, c.accent, wall: c.main) }; for z in [Float(0.0), 0.18, 0.36] { s.chochin(c, 1.90, 0.625, z, 0.030, c.vermilion) }
        // 燈串與人潮
        for i in 0..<4 { let x: Float = -1.88 + Float(i) * 1.20; s.cyl(0.010, 0.66, x, 0.034, 0.44, c.iron, seg: 6); if i < 3 { s.bulbs(V3(x, 0.68, 0.44), V3(x + 1.20, 0.68, 0.44), 13, [c.bulb, c.lit(c.second, day: 0.5), c.lit(c.main, day: 0.5)], sag: 0.10) } }
        for i in 0..<15 { let x: Float = -1.78 + Float(i) * 0.245; folk(s, x, 0.036, 0.10 + IsleScenery.noise(i, 5) * 0.26, tones[(i * 5 + 1) % 6].shade(0.1), 0.88 + IsleScenery.noise(i, 8) * 0.24, hair: i % 4 == 0 ? IslePaint(0.45, 0.30, 0.22) : IslePaint(0.18, 0.15, 0.16)) }
        s.cyl(0.0025, 0.16, -0.30, 0.13, 0.20, c.ink, seg: 3); s.ball(0.036, -0.30, 0.30, 0.20, c.vermilion.finished(.gloss), sy: 1.15, seg: 10)
    }

    private static func earthShrine(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.05)); s.box(0.70, 0.030, 0.56, 0.05, 0.034, 0.08, c.stone.shade(0.22), bevel: 0.004)
        // 老榕樹
        for (a, b, r) in [(V3(-0.28, 0.03, -0.30), V3(-0.25, 0.34, -0.27), Float(0.075)), (V3(-0.25, 0.32, -0.27), V3(-0.05, 0.60, -0.24), 0.050), (V3(-0.25, 0.32, -0.27), V3(-0.34, 0.60, -0.26), 0.045), (V3(-0.36, 0.03, -0.24), V3(-0.27, 0.24, -0.27), 0.034), (V3(-0.20, 0.03, -0.36), V3(-0.26, 0.22, -0.28), 0.032)] { s.rod(a, b, r, c.wood.shade(-0.1), seg: 9) }
        for (x, y, z, r, t) in [(Float(-0.24), Float(0.74), Float(-0.24), Float(0.22), Float(0)), (-0.02, 0.72, -0.24, 0.19, -0.08), (0.16, 0.66, -0.26, 0.14, 0.05), (-0.34, 0.62, -0.20, 0.13, 0.08), (-0.12, 0.86, -0.22, 0.17, 0.12), (-0.16, 0.64, -0.06, 0.13, 0.16)] { s.ball(r, x, y, z, c.leaf.shade(t), sy: 0.72, seg: 14) }
        for (x, z, h) in [(Float(-0.38), Float(-0.14), Float(0.20)), (-0.06, -0.10, 0.16), (0.10, -0.20, 0.18), (-0.30, -0.06, 0.15)] { s.rod(V3(x, 0.60, z), V3(x + 0.01, 0.60 - h, z), 0.004, c.wood, seg: 4) }; s.ring(0.082, 0.010, -0.272, 0.15, -0.292, c.vermilion, flat: true, seg: 16)
        // 小廟
        let b = s.block(0.42, 0.25, 0.28, 0.08, 0.064, -0.04, c.main)
        s.face(b) { s.box(0.26, 0.20, 0.010, 0, 0.010, 0, c.ink, bevel: 0); s.at(0, 0.02, 0.006) { let gold = c.gold.finished(.metal); s.cone(0.050, 0.034, 0.085, 0, 0, 0.004, gold, seg: 12); s.ball(0.032, 0, 0.108, 0.006, IslePaint(0.98, 0.80, 0.66), sz: 0.8, seg: 11); s.cone(0.024, 0.006, 0.055, 0, 0.050, 0.030, c.white, seg: 9); s.box(0.060, 0.022, 0.030, 0, 0.128, 0.004, c.vermilion, bevel: 0.005) }; for x in [Float(-0.165), 0.165] { s.box(0.044, 0.20, 0.014, x, 0.015, 0, c.second, bevel: 0); for k in 0..<3 { s.sign(x, 0.022 + Float(k) * 0.062, 0.036, 0.055, c.second, c.ink, out: 0.008, strokes: 1) } }; s.sign(0, 0.212, 0.20, 0.034, c.ink, c.gold, out: 0.014, strokes: 4) }
        s.windows(b, c, cols: 1, w: 0.09, h: 0.09, base: 0.09, .round, sides: [.left, .right, .back], frame: c.accent)
        s.curvedRoof(0.58, 0.44, 0.15, 0.08, b.top, -0.04, c.second, lift: 0.055)
        for x in [Float(-0.10), 0.26] { s.cyl(0.018, 0.245, x, 0.064, 0.145, c.vermilion, seg: 9) }; s.box(0.40, 0.020, 0.030, 0.08, 0.300, 0.145, c.accent, bevel: 0)
        for x in [Float(-0.06), 0.22] { s.chochin(c, x, 0.255, 0.155, 0.030, c.vermilion) }
        // 供桌、香爐、石獅
        s.box(0.30, 0.016, 0.10, 0.08, 0.150, 0.215, c.vermilion, bevel: 0.003); for x in [Float(-0.05), 0.21] { s.box(0.018, 0.09, 0.08, x, 0.064, 0.215, c.vermilion.shade(-0.15), bevel: 0) }; for (x, p) in [(Float(-0.03), c.gold.finished(.matte)), (0.19, IslePaint(0.96, 0.60, 0.20))] { for k in 0..<3 { s.ball(0.016, x + Float(k - 1) * 0.022, 0.180, 0.215, p, seg: 7) }; s.ball(0.016, x, 0.205, 0.215, p, seg: 7) }; s.cyl(0.030, 0.034, 0.08, 0.166, 0.215, c.gold, seg: 12); for k in [Float(-0.010), 0, 0.010] { s.cyl(0.002, 0.07, 0.08 + k, 0.195, 0.215, c.vermilion, seg: 3) }; s.smoke(0.08, 0.30, 0.215)
        s.lathe([(0.030, 0), (0.058, 0.030), (0.064, 0.060), (0.050, 0.075), (0.058, 0.085)], 0.08, 0.072, 0.36, c.gold.shade(-0.1), seg: 16); for i in 0..<3 { let a = Float(i) * 2.094; s.cyl(0.010, 0.045, 0.08 + cos(a) * 0.036, 0.034, 0.36 + sin(a) * 0.036, c.gold.shade(-0.2), seg: 6) }
        for x in [Float(-0.18), 0.34] { s.box(0.065, 0.035, 0.075, x, 0.034, 0.34, c.stone, bevel: 0.004); s.ball(0.025, x, 0.090, 0.332, c.stone.shade(0.2), sz: 1.2, seg: 9); s.ball(0.024, x, 0.126, 0.352, c.stone.shade(0.25), seg: 9) }; folk(s, -0.06, 0.034, 0.42, c.water, 0.9, hair: c.white)
        s.bench(c, -0.36, 0.034, 0.10, yaw: .pi / 2, w: 0.18, c.stone); s.pot(c, 0.42, 0.034, 0.12, 1.4, c.pink); s.bush(c, 0.40, 0.034, -0.38, 0.06)
    }

    private static func roofGarden(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone)
        let b = s.block(0.72, 0.66, 0.58, 0, 0.034, -0.06, c.main)
        s.face(b) { s.box(0.30, 0.20, 0.014, -0.17, 0, 0, c.iron, bevel: 0); for i in 0..<8 { s.box(0.29, 0.005, 0.018, -0.17, 0.012 + Float(i) * 0.024, 0, c.steel, bevel: 0) }; s.door(c, 0.16, 0.12, 0.20, c.vermilion); s.box(0.72, 0.016, 0.030, 0, 0.225, 0, c.main.shade(-0.12), bevel: 0)
            for r in 0..<2 { for x in [Float(-0.20), 0.16] { let y: Float = 0.275 + Float(r) * 0.205; s.window(c, x, y, 0.17, 0.11, .plain, frame: c.white); s.box(0.006, 0.11, 0.02, x, y, 0, c.white, bevel: 0); s.awning(x, y + 0.155, 0.22, 0.060, r == 0 ? c.second : c.accent, c.white, drop: 0.022) }; aircon(s, c, -0.02, 0.265 + Float(r) * 0.205) } }
        for side in [IsleSide.right, .left, .back] { s.face(b, side) { for r in 0..<2 { for x in [Float(-0.14), 0.13] { let y: Float = 0.275 + Float(r) * 0.205; s.window(c, x, y, 0.13, 0.12, .cross, frame: c.white); if side == .right && x > 0 { for k in 0..<5 { s.box(0.004, 0.10, 0.004, x - 0.068 + Float(k) * 0.034, y - 0.015, 0.040, c.second, bevel: 0) }; s.box(0.145, 0.005, 0.038, x, y - 0.018, 0.021, c.second, bevel: 0); s.box(0.145, 0.005, 0.038, x, y + 0.082, 0.021, c.second, bevel: 0) } } } } }
        s.parapet(b, c.main.shade(-0.08), floor: IslePaint(0.46, 0.66, 0.56), h: 0.055); let y = b.top + 0.014
        // 頂樓小屋
        let hut = s.block(0.30, 0.20, 0.24, -0.17, y, -0.20, c.cream); s.face(hut) { s.door(c, 0.06, 0.085, 0.145, c.second, step: false); s.window(c, -0.07, 0.065, 0.08, 0.07, .cross, frame: c.second) }; s.windows(hut, c, cols: 1, w: 0.09, h: 0.08, base: 0.07, sides: [.left, .right, .back], frame: c.second); s.at(-0.17, hut.top, -0.20, pitch: 0.10) { s.box(0.36, 0.010, 0.31, 0, 0, 0, c.second, bevel: 0); for i in 0..<9 { s.box(0.012, 0.018, 0.31, -0.16 + Float(i) * 0.040, 0, 0, c.second.shade(0.16), bevel: 0) } }
        tank(s, c, 0.24, y, -0.24, 1.15)
        // 葡萄棚、菜園、躺椅、曬衣繩
        for (x, z) in [(Float(0.04), Float(0.02)), (0.30, 0.02), (0.04, 0.18), (0.30, 0.18)] { s.cyl(0.007, 0.20, x, y, z, c.wood, seg: 5) }; for i in 0..<5 { s.box(0.30, 0.008, 0.010, 0.17, y + 0.20, 0.00 + Float(i) * 0.050, c.wood, bevel: 0) }; for i in 0..<9 { s.ball(0.034, 0.05 + IsleScenery.noise(i, 2) * 0.24, y + 0.215, 0.02 + IsleScenery.noise(i, 6) * 0.16, c.leaf.shade(Float(i % 3) * 0.08), sy: 0.6, seg: 8) }; for i in 0..<4 { s.ball(0.016, 0.08 + Float(i) * 0.06, y + 0.185, 0.05 + Float(i % 2) * 0.10, IslePaint(0.52, 0.34, 0.62), sy: 1.5, seg: 7) }
        s.table(c, 0.17, y, 0.10, c.white, r: 0.042); folk(s, 0.10, y, 0.11, c.accent, 0.85)
        for i in 0..<2 { s.box(0.18, 0.030, 0.050, -0.20, y, 0.05 + Float(i) * 0.085, c.wood.shade(0.1), bevel: 0.003); for k in 0..<4 { s.ball(0.019, -0.265 + Float(k) * 0.044, y + 0.040, 0.05 + Float(i) * 0.085, [c.leaf, c.leaf.shade(0.2)][k % 2], seg: 7); if (k + i) % 2 == 0 { s.ball(0.010, -0.265 + Float(k) * 0.044, y + 0.056, 0.060 + Float(i) * 0.085, c.accent, seg: 6) } } }
        for x in [Float(-0.33), 0.33] { s.cyl(0.005, 0.20, x, y, -0.05, c.steel, seg: 5) }; s.rod(V3(-0.33, y + 0.19, -0.05), V3(0.33, y + 0.19, -0.05), 0.002, c.white, seg: 3); for (i, p) in [c.accent, c.white, c.second, c.pink].enumerated() { s.box(0.055, 0.075, 0.005, 0.01 + Float(i) * 0.075 - 0.02, y + 0.113, -0.05, p, bevel: 0) }
        // 街邊
        scooter(s, c, -0.22, 0.37, 0.1, c.accent); scooter(s, c, 0.04, 0.38, 0.1, c.second); s.pot(c, 0.30, 0.034, 0.30, 1.5); s.pot(c, 0.40, 0.034, 0.30, 1.2, c.pink); s.cyl(0.012, 0.66, 0.44, 0.034, -0.42, c.stone.shade(-0.15), seg: 7); s.box(0.012, 0.012, 0.12, 0.44, 0.64, -0.40, c.iron, bevel: 0)
    }

    private static func oldCinema(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.stone.shade(0.1))
        let hall = s.block(1.50, 0.72, 1.06, 0, 0.034, -0.34, c.main.shade(-0.1)), front = s.block(1.62, 0.92, 0.34, 0, 0.034, 0.26, c.main)
        s.windows(hall, c, cols: 3, w: 0.16, h: 0.18, base: 0.36, .arch, sides: [.left, .right, .back], frame: c.accent); s.gableRoof(hall, 0.24, c.second.shade(-0.1), wall: c.main, over: 0.05, alongZ: true, ribs: 11)
        for side in [IsleSide.left, .right] { s.face(front, side) { s.window(c, 0, 0.58, 0.14, 0.20, .arch, frame: c.accent); s.window(c, 0, 0.14, 0.14, 0.16, .cross, frame: c.accent) } }
        s.face(front) {
            // 大門、售票亭、手繪看板
            for x in [Float(-0.20), 0.20] { s.slidingDoor(c, x, 0.28, 0.25, frame: c.second) }; for x in [Float(-0.62), 0.62] { s.box(0.24, 0.24, 0.014, x, 0.035, 0, c.accent, bevel: 0); s.box(0.20, 0.20, 0.018, x, 0.055, 0, x < 0 ? c.pink : IslePaint(0.40, 0.58, 0.78), bevel: 0); s.ball(0.055, x, 0.13, 0.008, x < 0 ? c.second : c.gold.finished(.matte), sz: 0.15, seg: 12); s.sign(x, 0.062, 0.17, 0.035, x < 0 ? c.pink : c.water, c.white, out: 0.011, strokes: 3) }
            s.box(1.10, 0.38, 0.030, 0, 0.45, 0, c.accent, bevel: 0.004)
            s.at(0, 0.47, 0.016) { s.box(1.04, 0.34, 0.006, 0, 0, 0, IslePaint(0.98, 0.72, 0.42), bevel: 0); s.disc(0.13, 0.010, 0.0, 0.17, 0, IslePaint(0.99, 0.86, 0.52), seg: 24)
                for (x, h, p) in [(Float(-0.36), Float(0.15), IslePaint(0.55, 0.38, 0.52)), (-0.16, 0.10, IslePaint(0.66, 0.44, 0.52)), (0.18, 0.12, IslePaint(0.55, 0.38, 0.52)), (0.38, 0.17, IslePaint(0.66, 0.44, 0.52))] { s.polygon([V3(x - 0.14, 0.002, 0.0135), V3(x + 0.14, 0.002, 0.0135), V3(x, h, 0.0135)], p) }
                for (x, hair, skin) in [(Float(-0.27), IslePaint(0.18, 0.14, 0.16), IslePaint(0.98, 0.82, 0.70)), (0.27, IslePaint(0.46, 0.24, 0.16), IslePaint(0.99, 0.87, 0.78))] { s.disc(0.105, 0.014, x, 0.185, 0.0, hair, seg: 20); s.disc(0.078, 0.019, x, 0.168, 0.0, skin, seg: 20); s.box(0.15, 0.055, 0.017, x, 0.004, 0, x < 0 ? c.accent : c.second, bevel: 0.0); for e in [Float(-0.026), 0.026] { s.disc(0.008, 0.021, x + e, 0.172, 0.0, c.ink, seg: 8) }; s.box(0.030, 0.008, 0.021, x, 0.128, 0, c.vermilion, bevel: 0) }
                s.box(0.015, 0.34, 0.010, -0.52, 0, 0, c.second, bevel: 0); s.box(0.015, 0.34, 0.010, 0.52, 0, 0, c.second, bevel: 0) } }
        // 雨遮與跑馬燈泡
        s.box(1.66, 0.050, 0.26, 0, 0.345, 0.55, c.second, bevel: 0.006); s.box(1.60, 0.006, 0.22, 0, 0.340, 0.55, c.lit(c.cream, day: 0.3), bevel: 0); for i in 0..<20 { s.ball(0.013, -0.80 + Float(i) * 0.0842, 0.370, 0.685, c.bulb, seg: 6) }; for x in [Float(-0.76), 0.76] { s.cyl(0.018, 0.31, x, 0.034, 0.64, c.accent, seg: 10) }
        // 階梯式女兒牆
        let y = front.top; s.box(1.66, 0.030, 0.38, 0, y, 0.26, c.second, bevel: 0.004); s.box(1.10, 0.10, 0.10, 0, y + 0.03, 0.37, c.main, bevel: 0.003); s.box(0.66, 0.10, 0.10, 0, y + 0.13, 0.37, c.main, bevel: 0.003); s.box(1.12, 0.014, 0.12, 0, y + 0.126, 0.37, c.second, bevel: 0); s.box(0.68, 0.016, 0.12, 0, y + 0.23, 0.37, c.second, bevel: 0); s.at(0, y + 0.045, 0.421) { s.sign(0, 0, 0.56, 0.16, c.main, c.lit(c.second, day: 0.35), out: 0, strokes: 3) }; for x in [Float(-0.44), 0.44] { s.star(0.040, x, y + 0.080, 0.421, c.gold, thick: 0.010) }
        s.box(0.16, 0.60, 0.055, 0.90, 0.50, 0.36, c.accent, bevel: 0.008); s.box(0.06, 0.02, 0.03, 0.82, 0.60, 0.36, c.iron, bevel: 0); s.box(0.06, 0.02, 0.03, 0.82, 1.0, 0.36, c.iron, bevel: 0); for yaw in [Float(0), .pi] { s.at(0.90, 0.52, 0.36, yaw: yaw) { s.at(0, 0, 0.0275) { for k in 0..<4 { s.sign(0, Float(k) * 0.140, 0.115, 0.125, c.accent, c.lit(IslePaint(1, 0.86, 0.48), day: 0.4), out: 0, strokes: 1) } } } }
        // 街景
        s.box(0.24, 0.15, 0.14, -0.62, 0.034, 0.80, c.vermilion, bevel: 0.006); s.box(0.22, 0.13, 0.11, -0.62, 0.184, 0.80, IslePaint(0.95, 0.97, 0.98).faded(0.5), bevel: 0); for i in 0..<9 { s.ball(0.022, -0.70 + Float(i % 5) * 0.040, 0.205 + Float(i / 5) * 0.030, 0.79 + Float(i % 2) * 0.02, c.cream, seg: 6) }; s.hip(0.27, 0.05, 0.17, -0.62, 0.314, 0.80, c.vermilion, topW: 0.1, topD: 0.05)
        for (x, z, p) in [(Float(-0.30), Float(0.78), c.water), (-0.22, 0.82, c.pink), (0.05, 0.74, c.accent), (0.14, 0.86, c.gold.finished(.matte)), (0.44, 0.80, c.vermilion)] { folk(s, x, 0.034, z, p, 1.1) }; scooter(s, c, 0.72, 0.84, 0.4, c.accent); s.tree(c, -0.86, 0.034, 0.52, 0.72); s.lamp(c, 0.90, 0.034, 0.62, h: 0.36)
    }

    private static func grandTemple(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.stone.shade(0.16)); for i in 0..<9 { s.box(0.006, 0.003, 0.84, -1.2 + Float(i) * 0.3, 0.034, 0.54, c.stone, bevel: 0) }; for i in 0..<3 { s.box(2.84, 0.003, 0.006, 0, 0.034, 0.24 + Float(i) * 0.28, c.stone, bevel: 0) }
        s.box(2.56, 0.085, 1.00, 0, 0.034, -0.42, c.stone.shade(0.28), bevel: 0.005); s.box(2.57, 0.014, 1.01, 0, 0.100, -0.42, c.accent, bevel: 0)
        let y: Float = 0.119
        let mid = s.block(1.00, 0.42, 0.72, 0, y, -0.46, c.main), leftHall = s.block(0.66, 0.34, 0.66, -0.84, y, -0.46, c.main), rightHall = s.block(0.66, 0.34, 0.66, 0.84, y, -0.46, c.main)
        for (b, left) in [(leftHall, true), (rightHall, false)] { s.face(b) { s.door(c, 0, 0.18, 0.24, c.accent, step: false); for x in [Float(-0.21), 0.21] { s.window(c, x, 0.13, 0.11, 0.11, .round, frame: c.second) } }; s.windows(b, c, cols: 2, w: 0.12, h: 0.12, base: 0.12, .round, sides: [left ? .left : .right, .back], frame: c.second); for x in [Float(-0.28), 0.28] { s.cyl(0.026, 0.335, b.x + x, y, 0.0 - 0.06, c.vermilion, seg: 12) } }
        s.face(mid) { s.box(0.30, 0.30, 0.016, 0, 0, 0, c.second, bevel: 0); for k in [Float(-0.07), 0.07] { s.box(0.13, 0.28, 0.022, k, 0, 0, c.vermilion.shade(-0.25), bevel: 0); s.ball(0.040, k, 0.17, 0.010, c.accent, sz: 0.15, seg: 10); for r in 0..<3 { for q in 0..<3 { s.ball(0.006, k - 0.04 + Float(q) * 0.04, 0.03 + Float(r) * 0.035, 0.012, c.gold, seg: 4) } } }; for x in [Float(-0.33), 0.33] { s.window(c, x, 0.11, 0.17, 0.17, .round, frame: c.second); s.box(0.24, 0.05, 0.014, x, 0.02, 0, c.accent, bevel: 0) }; s.sign(0, 0.315, 0.36, 0.075, c.ink, c.gold, out: 0.020, strokes: 4) }; s.windows(mid, c, cols: 3, w: 0.14, h: 0.14, base: 0.14, .round, sides: [.back], frame: c.second)
        // 盤龍柱
        for x in [Float(-0.40), -0.20, 0.20, 0.40] { s.cyl(0.034, 0.42, x, y, 0.02, c.stone.shade(0.2), seg: 12); s.cyl(0.046, 0.030, x, y, 0.02, c.stone, seg: 12); var last = V3(x + 0.038, y + 0.05, 0.02); for k in 1...16 { let t = Float(k) / 16, a = t * 11, p = V3(x + cos(a) * 0.038, y + 0.05 + t * 0.32, 0.02 + sin(a) * 0.038); s.rod(last, p, 0.011, c.accent, seg: 5); last = p }; s.ball(0.019, last.x, last.y + 0.005, last.z, c.accent.shade(0.15), seg: 7) }; s.box(1.02, 0.040, 0.050, 0, y + 0.415, 0.02, c.accent, bevel: 0.002); s.box(1.02, 0.014, 0.056, 0, y + 0.430, 0.02, c.second, bevel: 0)
        // 屋頂：左右低、中央重簷
        for x in [Float(-0.84), 0.84] { s.curvedRoof(0.86, 0.96, 0.22, x, y + 0.335, -0.42, c.second, lift: 0.08) }
        s.curvedRoof(1.24, 1.08, 0.18, 0, y + 0.455, -0.42, c.second, lift: 0.09); let u = s.block(0.84, 0.20, 0.46, 0, y + 0.56, -0.44, c.main); s.face(u) { s.sign(0, 0.07, 0.30, 0.075, c.accent, c.gold, out: 0.014, strokes: 3); for x in [Float(-0.28), 0.28] { s.window(c, x, 0.065, 0.11, 0.08, .plain, frame: c.second) } }; s.curvedRoof(1.16, 0.86, 0.26, 0, u.top - 0.01, -0.44, c.second, lift: 0.12)
        // 剪黏：雙龍護珠
        let ridge = u.top + 0.262
        s.ball(0.040, 0, ridge + 0.095, -0.44, c.lit(c.vermilion, day: 0.3).finished(.gloss), seg: 12); for i in 0..<7 { let a = Float(i) / 7 * 2 * .pi; s.cone(0.014, 0.002, 0.035, cos(a) * 0.026, ridge + 0.118 + sin(a) * 0.012, -0.44 + sin(a) * 0.012, c.lit(c.gold, day: 0.3), seg: 5) }; s.cyl(0.014, 0.075, 0, ridge - 0.005, -0.44, c.gold, seg: 8)
        for side in [Float(-1), 1] { var last = V3(side * 0.44, ridge + 0.055, -0.44); for k in 1...18 { let t = Float(k) / 18, p = V3(side * (0.44 - t * 0.31), ridge + 0.045 + sin(t * 9) * 0.028 + t * 0.030, -0.44 + cos(t * 9) * 0.012), tone = k % 2 == 0 ? c.accent : c.accent.shade(0.25); s.rod(last, p, 0.010 + 0.012 * sin(.pi * min(1, t * 0.8 + 0.2)), tone, seg: 7); if k % 3 == 0 { s.cone(0.010, 0.001, 0.030, p.x, p.y + 0.014, p.z, c.vermilion, seg: 4) }; last = p }; for k in [Float(-0.36), -0.24] { s.cyl(0.006, 0.05, side * k, ridge + 0.005, -0.44, c.gold, seg: 5) }
            s.ball(0.030, last.x - side * 0.012, last.y + 0.006, last.z, c.accent.shade(0.1), sx: 1.3, seg: 9); for e in [Float(-0.012), 0.012] { s.rod(V3(last.x, last.y + 0.025, last.z + e), V3(last.x + side * 0.030, last.y + 0.060, last.z + e * 2), 0.004, c.gold, seg: 4) } }
        // 中埕：大香爐、燈籠陣、石獅、金爐
        s.steps(0, 0.085, 0.50, 0.085, 3, c.stone.shade(0.2), run: 0.055, y: 0.034)
        s.at(0, 0.034, 0.56) { s.cyl(0.14, 0.030, 0, 0, 0, c.stone, seg: 18); for i in 0..<3 { let a = Float(i) * 2.094 + 0.5; s.cyl(0.018, 0.09, cos(a) * 0.075, 0.026, sin(a) * 0.075, c.gold.shade(-0.2), seg: 8) }; s.lathe([(0.055, 0.09), (0.110, 0.130), (0.122, 0.185), (0.100, 0.215), (0.115, 0.230)], 0, 0, 0, c.gold, seg: 22); for side in [Float(-1), 1] { s.ring(0.035, 0.010, side * 0.135, 0.235, 0, c.gold, seg: 12) }; for i in 0..<9 { let a = Float(i) * 2.4, r: Float = 0.018 * Float(i).squareRoot() * 1.5; s.cyl(0.003, 0.10, cos(a) * r, 0.205, sin(a) * r, c.vermilion, seg: 3) }; s.cyl(0.10, 0.006, 0, 0.212, 0, c.stone.shade(-0.2), seg: 16); s.smoke(0, 0.38, 0) }
        for side in [Float(-1), 1] { s.box(0.15, 0.10, 0.18, side * 0.52, 0.034, 0.34, c.stone.shade(0.1), bevel: 0.006); s.at(side * 0.52, 0.134, 0.34) { let p = c.stone.shade(0.28); s.ball(0.050, 0, 0.050, -0.030, p, sz: 1.35, seg: 11); s.ball(0.054, 0, 0.122, 0.028, p.shade(-0.1), seg: 12); s.ball(0.040, 0, 0.122, 0.046, p, seg: 11); s.box(0.040, 0.014, 0.02, 0, 0.100, 0.078, c.vermilion, bevel: 0.003); for e in [Float(-0.026), 0.026] { s.rod(V3(e, 0.065, 0.025), V3(e, 0.010, 0.065), 0.015, p); s.ball(0.007, e * 0.6, 0.134, 0.082, c.ink, seg: 5) } }
            s.cyl(0.012, 0.62, side * 1.28, 0.034, 0.80, c.iron, seg: 7); s.cyl(0.012, 0.62, side * 1.28, 0.034, 0.30, c.iron, seg: 7) }
        for z in [Float(0.30), 0.80] { let n = 11; var last = V3(-1.28, 0.645, z); for i in 0...n { let t = Float(i) / Float(n), p = V3(-1.28 + 2.56 * t, 0.645 - sin(t * .pi) * 0.06, z); if i > 0 { s.rod(last, p, 0.003, c.ink, seg: 3) }; last = p; if i > 0 && i < n { s.chochin(c, p.x, p.y - 0.040, z, 0.036, i % 2 == 0 ? c.vermilion : c.second) } } }
        s.at(1.20, 0.034, 0.54) { s.cyl(0.10, 0.05, 0, 0, 0, c.stone, seg: 6); s.cyl(0.080, 0.16, 0, 0.05, 0, c.main, seg: 6); s.box(0.055, 0.060, 0.02, 0, 0.09, 0.064, c.ink, bevel: 0); s.cone(0.125, 0.045, 0.06, 0, 0.21, 0, c.second, seg: 6); s.cyl(0.050, 0.07, 0, 0.265, 0, c.main, seg: 6); s.cone(0.085, 0.010, 0.07, 0, 0.33, 0, c.second, seg: 6); s.ball(0.014, 0, 0.41, 0, c.gold, seg: 7) }
        s.tree(c, -1.18, 0.034, 0.52, 1.1); for (x, z, p) in [(Float(-0.72), Float(0.62), c.water), (-0.62, 0.70, c.pink), (0.30, 0.78, c.accent), (0.78, 0.56, c.gold.finished(.matte)), (0.86, 0.66, c.white), (-0.20, 0.84, c.vermilion)] { folk(s, x, 0.034, z, p, 1.1) }
    }
}
