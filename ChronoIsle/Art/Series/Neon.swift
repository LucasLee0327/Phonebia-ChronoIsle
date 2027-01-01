import Foundation

/// 霓虹未眠：便利商店、街機與凌晨兩點的招牌。
extension IsleSeriesArt {
    static let neon: [IsleSeriesArt] = [
        IsleSeriesArt(.neon, "vending_corner", "販賣機轉角", .ed1Common, .single, "#E5484D", "#3B82F6", "#F8FAFC", "整條街都睡了，只有它還亮著", vendingCorner),
        IsleSeriesArt(.neon, "record_shop", "黑膠唱片行", .ed1Common, .single, "#7C5CD6", "#F472B6", "#FDE68A", "聽完 A 面，要站起來翻面", recordShop),
        IsleSeriesArt(.neon, "subway_mouth", "地鐵出口", .ed1Common, .single, "#0EA5A4", "#F8FAFC", "#FACC15", "末班車走了，風還留在樓梯間", subwayMouth),
        IsleSeriesArt(.neon, "midnight_mart", "深夜便利店", .ed1Common, .duo, "#F8FAFC", "#16A34A", "#F97316", "叮咚，歡迎光臨這個還醒著的世界", midnightMart),
        IsleSeriesArt(.neon, "capsule_hotel", "膠囊旅店", .ed2Craft, .single, "#E2E8F0", "#6366F1", "#67E8F9", "一格一格的夢，整整齊齊疊好", capsuleHotel),
        IsleSeriesArt(.neon, "arcade_hall", "像素遊藝場", .ed2Craft, .duo, "#312E81", "#22D3EE", "#F472B6", "投一枚代幣，就只玩一局", arcadeHall),
        IsleSeriesArt(.neon, "karaoke_box", "練歌房", .ed2Craft, .single, "#DB2777", "#FDE68A", "#38BDF8", "走音也沒關係，門有隔音", karaokeBox),
        IsleSeriesArt(.neon, "neon_tower", "霓虹雜居大樓", .ed3Landmark, .single, "#334155", "#F43F5E", "#22D3EE", "每一層都有一個不想回家的理由", neonTower),
        IsleSeriesArt(.neon, "scramble_crossing", "百字路口", .ed3Landmark, .square, "#475569", "#38BDF8", "#F472B6", "綠燈亮起，所有人一起往前走", scrambleCrossing),
    ]

    /// 直立霓虹招牌，貼在牆面外側，兩面都看得到。
    private static func blade(_ s: IsleSculptor, _ x: Float, _ y: Float, _ w: Float, _ h: Float, _ board: IslePaint, _ ink: IslePaint, _ strokes: Int) {
        for k in [Float(0.18), 0.82] { s.box(0.010, 0.010, 0.05, x, y + h * k, 0.025, IslePaint(0.3, 0.3, 0.36), bevel: 0) }
        s.at(x, y, 0.05 + w / 2, yaw: .pi / 2) {
            s.box(w, h, 0.034, 0, 0, 0, board, bevel: 0.004)
            s.at(0, 0, 0.012) { s.sign(0, 0.012, w - 0.02, h - 0.024, board.shade(-0.1), ink, strokes: strokes) }
            s.at(0, 0, -0.012, yaw: .pi) { s.sign(0, 0.012, w - 0.02, h - 0.024, board.shade(-0.1), ink, strokes: strokes) }
        }
    }

    private static func street(_ s: IsleSculptor, _ c: IslePalette, _ footprint: IsleFootprint) {
        s.pad(footprint, IslePaint(0.50, 0.53, 0.60))
    }

    private static func vending(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ paint: IslePaint, _ k: Int) {
        s.at(x, 0.035, z) {
            let b = s.block(0.20, 0.42, 0.17, 0, 0, 0, paint, bevel: 0.010)
            s.face(b) {
                s.box(0.165, 0.215, 0.012, 0, 0.17, 0, c.lit(IslePaint(0.90, 0.97, 1), day: 0.35), bevel: 0)
                for r in 0..<3 {
                    s.box(0.155, 0.006, 0.022, 0, 0.178 + Float(r) * 0.066, 0, c.white, bevel: 0)
                    for i in 0..<5 { s.cyl(0.011, 0.042, -0.060 + Float(i) * 0.030, 0.184 + Float(r) * 0.066, 0.011, [c.vermilion, c.gold, IslePaint(0.30, 0.66, 0.44), IslePaint(0.34, 0.56, 0.92), c.white][(i + r + k) % 5], seg: 7) }
                }
                s.box(0.11, 0.045, 0.012, -0.02, 0.055, 0, c.ink, bevel: 0)
                s.box(0.028, 0.065, 0.014, 0.062, 0.085, 0, c.white, bevel: 0)
                s.box(0.16, 0.022, 0.012, 0, 0.392, 0, paint.shade(0.4), bevel: 0)
            }
        }
    }

    private static func vendingCorner(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        s.box(0.84, 0.55, 0.06, 0, 0.035, -0.37, c.slate, bevel: 0.006)
        for i in 0..<6 { s.box(0.84, 0.006, 0.066, 0, 0.11 + Float(i) * 0.08, -0.37, c.slate.shade(-0.2), bevel: 0) }
        vending(s, c, -0.27, -0.24, c.main, 0)
        vending(s, c, -0.05, -0.24, c.second, 2)
        vending(s, c, 0.17, -0.24, c.accent, 1)
        s.at(0, 0.56, -0.37) { s.box(0.84, 0.022, 0.38, 0, 0.022, 0.16, c.ink, bevel: 0.004); s.box(0.80, 0.008, 0.02, 0, 0.014, 0.30, c.lit(IslePaint(0.5, 0.9, 1), day: 0.3), bevel: 0) }
        // 回收桶、街貓與單車
        for (i, x) in [Float(0.345), 0.345].enumerated() { let z: Float = -0.28 + Float(i) * 0.14; s.box(0.10, 0.20, 0.11, x, 0.035, z, i == 0 ? IslePaint(0.30, 0.66, 0.44) : c.second, bevel: 0.006); s.disc(0.024, 0.008, x, 0.19, z + 0.050, c.ink, seg: 10) }
        s.bench(c, -0.12, 0.035, 0.12, yaw: 0, w: 0.34, c.wood.shade(0.2))
        let cat = IslePaint(0.26, 0.26, 0.32)
        s.ball(0.036, 0.18, 0.066, 0.20, cat, sy: 1.1, seg: 9)
        s.ball(0.026, 0.19, 0.118, 0.215, cat, seg: 9)
        for k in [Float(-0.013), 0.013] { s.cone(0.008, 0.001, 0.018, 0.19 + k, 0.136, 0.212, cat, seg: 4); s.ball(0.004, 0.19 + k * 0.8, 0.122, 0.239, c.bulb, seg: 4) }
        s.lamp(c, -0.38, 0.035, 0.34, h: 0.46)
        s.box(0.60, 0.004, 0.03, 0.06, 0.035, 0.40, c.gold, bevel: 0)
    }

    private static func recordShop(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        let b = s.block(0.70, 0.56, 0.54, 0, 0.035, -0.12, c.main)
        s.face(b) {
            s.box(0.38, 0.22, 0.016, -0.12, 0.055, 0, c.second, bevel: 0)
            s.box(0.35, 0.19, 0.022, -0.12, 0.070, 0, c.window, bevel: 0)
            for i in 0..<3 { s.disc(0.046, 0.012, -0.235 + Float(i) * 0.115, 0.165, 0.008, c.ink, seg: 16); s.disc(0.016, 0.016, -0.235 + Float(i) * 0.115, 0.165, 0.008, [c.second, c.accent, IslePaint(0.4, 0.8, 0.9)][i], seg: 10) }
            s.door(c, 0.20, 0.14, 0.23, c.accent)
            s.awning(0, 0.335, 0.70, 0.12, c.second, c.white, drop: 0.045)
            s.sign(-0.10, 0.40, 0.36, 0.10, c.ink, c.lit(c.accent, day: 0.3), strokes: 4)
        }
        s.windows(b, c, cols: 2, w: 0.12, h: 0.14, base: 0.28, .plain, sides: [.right, .back, .left], frame: c.second)
        s.parapet(b, c.second, floor: c.slate, h: 0.05)
        // 屋頂大黑膠
        s.at(0.04, b.top + 0.19, -0.12) {
            s.disc(0.19, 0.030, 0, 0, -0.015, c.ink, seg: 28)
            for r in [Float(0.165), 0.135, 0.105] { s.ring(r, 0.003, 0, 0, 0.016, c.ink.shade(0.3), seg: 24); s.ring(r, 0.003, 0, 0, -0.016, c.ink.shade(0.3), seg: 24) }
            s.disc(0.072, 0.040, 0, 0, -0.020, c.lit(c.second, day: 0.25), seg: 20)
            s.disc(0.010, 0.046, 0, 0, -0.023, c.white, seg: 8)
            for x in [Float(-0.09), 0.09] { s.rod(V3(x, -0.18, 0), V3(x * 0.6, -0.14, 0), 0.010, c.iron) }
        }
        for (i, x) in [Float(-0.28), -0.14].enumerated() { s.crate(c, x, 0.035, 0.27, [c.accent, c.pink][i]); for k in 0..<4 { s.box(0.070, 0.055, 0.008, x, 0.072, 0.245 + Float(k) * 0.016, [c.second, c.accent, c.ink, IslePaint(0.4, 0.8, 0.9)][(k + i) % 4], bevel: 0) } }
        s.face(b, .right) { blade(s, 0.10, 0.20, 0.09, 0.26, c.ink, c.lit(c.second, day: 0.35), 3) }
    }

    private static func subwayMouth(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        // 樓梯往下（用深色階梯示意，不真的挖穿地面）
        s.box(0.52, 0.012, 0.62, -0.06, 0.032, -0.02, c.ink, bevel: 0)
        for i in 0..<6 { s.box(0.46, 0.100 - Float(i) * 0.014, 0.075, -0.06, 0.040, 0.245 - Float(i) * 0.080, c.stone.shade(-0.04 - Float(i) * 0.10), bevel: 0.002); s.box(0.46, 0.005, 0.010, -0.06, 0.139 - Float(i) * 0.014, 0.278 - Float(i) * 0.080, c.gold, bevel: 0) }
        for side in [Float(-1), 1] { s.box(0.04, 0.23, 0.70, -0.06 + side * 0.27, 0.035, -0.03, c.main, bevel: 0.006); s.box(0.044, 0.03, 0.704, -0.06 + side * 0.27, 0.20, -0.03, c.second, bevel: 0) }
        s.box(0.58, 0.44, 0.04, -0.06, 0.035, -0.37, c.main, bevel: 0.006)
        s.box(0.44, 0.24, 0.010, -0.06, 0.16, -0.346, c.ink, bevel: 0)
        s.at(-0.06, 0.20, -0.342) { s.sign(0, 0.07, 0.34, 0.09, c.second, c.main, strokes: 4) }
        // 玻璃弧頂
        for z in [Float(-0.33), -0.02, 0.30] { s.at(-0.06, 0.265, z) { s.archway(0.50, 0.10, 0.022, 0.022, c.second, seg: 12) } }
        for i in 0..<12 {
            let a0 = Float(i) / 12 * .pi, a1 = Float(i + 1) / 12 * .pi, r: Float = 0.262
            let p = V3(-0.06 + cos(a0) * r, 0.365 + sin(a0) * r, 0), q = V3(-0.06 + cos(a1) * r, 0.365 + sin(a1) * r, 0), k = V3(0, 0, 0.30), m = V3(0, 0, -0.33)
            s.polygon([p + k, p + m, q + m, q + k], c.glass)
        }
        for a in [Float(0.5), 1.0, 1.57, 2.14, 2.64] { s.rod(V3(-0.06 + cos(a) * 0.262, 0.365 + sin(a) * 0.262, -0.33), V3(-0.06 + cos(a) * 0.262, 0.365 + sin(a) * 0.262, 0.30), 0.006, c.second, seg: 5) }
        // 站名柱
        s.box(0.05, 0.62, 0.05, 0.36, 0.035, 0.24, c.ink, bevel: 0.004)
        s.at(0.36, 0.74, 0.24) { s.disc(0.11, 0.05, 0, 0, -0.025, c.lit(c.main, day: 0.3), seg: 22); s.disc(0.080, 0.056, 0, 0, -0.028, c.second, seg: 20); s.box(0.20, 0.036, 0.062, 0, -0.018, 0, c.main, bevel: 0) }
        s.box(0.12, 0.14, 0.05, 0.36, 0.035, -0.26, c.accent, bevel: 0.006)
        s.pot(c, 0.38, 0.035, 0.0, 1.4)
    }

    private static func midnightMart(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .duo)
        let b = s.block(1.50, 0.42, 0.58, -0.10, 0.035, -0.13, c.main)
        s.face(b) {
            s.box(1.38, 0.28, 0.014, 0, 0.03, 0, c.ink, bevel: 0)
            for i in 0..<5 where i != 2 { s.box(0.255, 0.255, 0.020, -0.544 + Float(i) * 0.272, 0.042, 0, c.window, bevel: 0) }
            s.slidingDoor(c, 0, 0.24, 0.27, frame: c.second)
            for i in [0, 1, 3, 4] { let x: Float = -0.544 + Float(i) * 0.272; for k in 0..<5 { s.box(0.036, 0.05 + Float((k + i) % 3) * 0.016, 0.010, x - 0.088 + Float(k) * 0.044, 0.046, 0.012, [c.accent, c.second, c.gold, c.vermilion, IslePaint(0.34, 0.56, 0.92)][(k * 2 + i) % 5], bevel: 0) } }
        }
        // 三色招牌帶
        for side in IsleSide.allCases {
            s.face(b, side) { let w = b.width(side) + 0.04; for (k, p) in [c.accent, c.main, c.second].enumerated() { s.box(w, 0.036, 0.040, 0, 0.318 + Float(k) * 0.036, 0, c.lit(p, day: 0.10), bevel: 0) } }
        }
        s.face(b) { s.at(-0.36, 0, 0.022) { s.sign(0, 0.325, 0.34, 0.090, c.white, c.second, strokes: 5) } }
        s.windows(b, c, cols: 2, w: 0.14, h: 0.12, base: 0.12, .plain, sides: [.back, .right, .left])
        s.parapet(b, c.main, floor: c.stone, h: 0.04, over: 0.02)
        for x in [Float(-0.50), 0.18] { s.box(0.18, 0.10, 0.14, x, b.top + 0.01, -0.22, c.steel, bevel: 0.006); s.cyl(0.048, 0.012, x, b.top + 0.108, -0.22, c.ink, seg: 12) }
        // 立招、垃圾桶、腳踏車架
        s.cyl(0.018, 0.64, 0.80, 0.035, 0.30, c.steel, seg: 8)
        s.at(0.80, 0.60, 0.30) { s.box(0.20, 0.24, 0.05, 0, 0, 0, c.main, bevel: 0.008); for side in [Float(0), .pi] { s.at(0, 0, 0, yaw: side) { s.box(0.19, 0.07, 0.054, 0, 0.16, 0, c.lit(c.accent, day: 0.2), bevel: 0); s.box(0.19, 0.07, 0.054, 0, 0.01, 0, c.lit(c.second, day: 0.2), bevel: 0) } } }
        for i in 0..<3 { s.box(0.085, 0.15, 0.085, -0.76 + Float(i) * 0.10, 0.035, 0.23, [c.second, c.accent, IslePaint(0.34, 0.56, 0.92)][i], bevel: 0.006); s.box(0.05, 0.025, 0.088, -0.76 + Float(i) * 0.10, 0.145, 0.23, c.ink, bevel: 0) }
        vending(s, c, 0.78, -0.18, IslePaint(0.34, 0.56, 0.92), 1)
        for i in 0..<4 { s.box(0.010, 0.004, 0.18, 0.18 + Float(i) * 0.14, 0.035, 0.38, c.white, bevel: 0) }
        s.box(0.28, 0.006, 0.12, -0.10, 0.035, 0.24, c.ink, bevel: 0)
    }

    private static func capsuleHotel(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        let core = s.block(0.34, 1.12, 0.34, -0.04, 0.035, -0.08, c.slate)
        for lvl in 0..<4 {
            for k in 0..<4 {
                // 每層四個艙，交錯旋出
                let yaw = Float(k) * .pi / 2 + (lvl % 2 == 0 ? 0 : 0.0), shift: Float = (lvl + k) % 2 == 0 ? 0.055 : -0.055
                s.at(-0.04, 0.24 + Float(lvl) * 0.225, -0.08, yaw: yaw) {
                    let m = s.block(0.27, 0.195, 0.16, shift, 0, 0.235, c.main.shade(Float((lvl + k) % 3) * -0.04), bevel: 0.030)
                    s.face(m) {
                        s.disc(0.070, 0.012, 0, 0.098, 0, c.second, seg: 18)
                        s.disc(0.054, 0.018, 0, 0.098, 0, (lvl * 3 + k) % 4 == 1 ? c.ink : c.window, seg: 18)
                        s.box(0.24, 0.010, 0.006, 0, 0.006, 0, c.lit(c.accent, day: 0.3), bevel: 0)
                    }
                }
            }
        }
        s.face(core) { s.at(0, 0, 0.0) { s.slidingDoor(c, 0, 0.20, 0.17, frame: c.accent) } }
        s.box(0.38, 0.05, 0.38, -0.04, core.top, -0.08, c.main, bevel: 0.012)
        s.at(-0.04, core.top + 0.05, -0.08) { s.box(0.26, 0.11, 0.03, 0, 0, 0, c.ink, bevel: 0.004); for y in [Float(0), .pi] { s.at(0, 0, 0, yaw: y) { s.at(0, 0, 0.012) { s.sign(0, 0.008, 0.24, 0.092, c.ink, c.lit(c.accent, day: 0.4), strokes: 4) } } } }
        s.cyl(0.006, 0.20, 0.08, core.top + 0.04, -0.18, c.iron, seg: 5)
        s.ball(0.012, 0.08, core.top + 0.25, -0.18, c.lit(c.vermilion, day: 0.3), seg: 6)
        for x in [Float(-0.38), 0.34] { s.pot(c, x, 0.035, 0.36, 1.6) }
        s.box(0.10, 0.14, 0.10, 0.37, 0.035, 0.18, c.second, bevel: 0.01)
    }

    private static func arcadeHall(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .duo)
        let b = s.block(1.62, 0.66, 0.58, 0, 0.035, -0.14, c.main)
        let pixelA = c.lit(c.second, day: 0.35), pixelB = c.lit(c.accent, day: 0.35), pixelC = c.lit(c.gold.finished(.matte), day: 0.35)
        s.face(b) {
            s.box(1.44, 0.26, 0.014, 0, 0.02, 0, c.ink, bevel: 0)
            s.box(1.40, 0.24, 0.018, 0, 0.02, 0, c.window.shade(-0.1), bevel: 0)
            // 櫥窗裡的夾娃娃機與街機
            for i in 0..<5 where i != 2 {
                let x: Float = -0.56 + Float(i) * 0.28
                s.box(0.17, 0.21, 0.05, x, 0.02, 0, i % 2 == 0 ? c.accent : c.second, bevel: 0.004)
                s.box(0.14, 0.10, 0.056, x, 0.105, 0, c.lit(IslePaint(0.85, 0.96, 1), day: 0.3), bevel: 0)
                for k in 0..<3 { s.ball(0.018, x - 0.04 + Float(k) * 0.04, 0.122, 0.030, [c.pink, c.gold, c.white][k], seg: 6) }
                s.box(0.16, 0.016, 0.085, x, 0.085, 0, c.ink, bevel: 0)
                s.ball(0.010, x - 0.04, 0.112, 0.036, c.vermilion, seg: 5)
            }
            s.slidingDoor(c, 0, 0.24, 0.25, frame: c.second)
            s.box(1.62, 0.022, 0.05, 0, 0.30, 0, pixelA, bevel: 0)
            s.box(1.62, 0.022, 0.05, 0, 0.625, 0, pixelB, bevel: 0)
            s.sign(0.10, 0.36, 0.66, 0.22, c.ink, pixelC, strokes: 4)
            // 像素小怪獸
            let ghost = ["0111110", "1111111", "1011101", "1111111", "1101011"]
            for (side, paint) in [(Float(-0.55), pixelB), (0.64, pixelA)] { for (r, line) in ghost.enumerated() { for (k, ch) in line.enumerated() where ch == "1" { s.box(0.030, 0.034, 0.020, side - 0.090 + Float(k) * 0.030, 0.515 - Float(r) * 0.034, 0, paint, bevel: 0) } } }
        }
        for side in [IsleSide.right, .left] { s.face(b, side) { for r in 0..<4 { for k in 0..<5 where (r * 2 + k * 3) % 4 != 0 { s.box(0.075, 0.075, 0.010, -0.19 + Float(k) * 0.095, 0.20 + Float(r) * 0.095, 0, [c.second, c.accent, c.gold, c.main.shade(0.25)][(r + k) % 4], bevel: 0) } } } }
        s.windows(b, c, cols: 5, w: 0.13, h: 0.12, base: 0.36, .plain, sides: [.back])
        s.parapet(b, c.main.shade(0.15), floor: c.slate, h: 0.05)
        // 屋頂方塊與搖桿
        let cells: [(Int, Int, Int)] = [(0, 0, 0), (1, 0, 0), (2, 0, 0), (1, 1, 0), (4, 0, 1), (5, 0, 1), (5, 1, 1), (6, 1, 1)]
        for p in cells { s.box(0.105, 0.105, 0.105, -0.58 + Float(p.0) * 0.107, b.top + 0.014 + Float(p.1) * 0.107, -0.16, p.2 == 0 ? pixelB : pixelA, bevel: 0.008) }
        s.cone(0.10, 0.07, 0.05, 0.54, b.top + 0.012, -0.14, c.ink, seg: 14)
        s.rod(V3(0.54, b.top + 0.05, -0.14), V3(0.57, b.top + 0.20, -0.12), 0.014, c.steel)
        s.ball(0.050, 0.575, b.top + 0.235, -0.118, c.vermilion.finished(.gloss), seg: 12)
        for x in [Float(-0.72), 0.72] { s.box(0.10, 0.20, 0.05, x, 0.035, 0.30, c.ink, bevel: 0.005); s.at(x, 0.06, 0.326) { s.sign(0, 0, 0.08, 0.15, c.accent, c.white, out: 0, strokes: 3) } }
    }

    private static func karaokeBox(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        let b = s.block(0.66, 0.74, 0.54, -0.02, 0.035, -0.12, c.main)
        s.face(b) {
            s.slidingDoor(c, 0, 0.24, 0.20, frame: c.second)
            s.box(0.66, 0.018, 0.07, 0, 0.235, 0, c.lit(c.accent, day: 0.4), bevel: 0)
            for r in 0..<2 { for k in 0..<3 {
                let x: Float = -0.205 + Float(k) * 0.205, y: Float = 0.275 + Float(r) * 0.225
                s.box(0.18, 0.19, 0.012, x, y, 0, c.second, bevel: 0)
                s.box(0.16, 0.17, 0.018, x, y + 0.01, 0, c.lit([c.accent, c.pink, IslePaint(0.6, 0.5, 0.95)][(r + k) % 3], day: 0.22), bevel: 0)
                s.ball(0.026, x, y + 0.095, 0.006, c.ink, sz: 0.3, seg: 8)
                s.box(0.055, 0.075, 0.021, x, y + 0.01, 0, c.ink, bevel: 0)
                s.rod(V3(x + 0.03, y + 0.05, 0.014), V3(x + 0.045, y + 0.115, 0.014), 0.006, c.ink, seg: 4)
            } }
        }
        s.windows(b, c, cols: 2, rows: 2, w: 0.13, h: 0.13, base: 0.28, step: 0.225, .plain, sides: [.right, .left, .back], frame: c.second)
        s.parapet(b, c.second, floor: c.slate, h: 0.05)
        // 屋頂大麥克風
        s.at(-0.02, b.top + 0.02, -0.12, roll: -0.38) {
            s.cone(0.040, 0.066, 0.26, 0, 0, 0, c.ink, seg: 14)
            s.cyl(0.078, 0.028, 0, 0.255, 0, c.gold, seg: 16)
            s.ball(0.098, 0, 0.350, 0, c.steel, seg: 16)
            for k in 0..<3 { s.ring(0.099 - Float(abs(k - 1)) * 0.012, 0.004, 0, 0.315 + Float(k) * 0.035, 0, c.slate, flat: true, seg: 18) }
        }
        for (x, y, k) in [(Float(-0.26), Float(0.16), Float(1)), (0.26, 0.08, 0.8)] {
            s.cyl(0.008, y, x, b.top + 0.014, -0.02, c.iron, seg: 5)
            s.at(x, b.top + y, -0.02) { let p = c.lit(c.accent, day: 0.4); s.ball(0.030 * k, 0, 0, 0, p, sx: 1.2, sz: 0.6, seg: 8); s.box(0.010, 0.11 * k, 0.010, 0.028 * k, 0, 0, p, bevel: 0); s.box(0.045 * k, 0.018, 0.010, 0.046 * k, 0.095 * k, 0, p, bevel: 0) }
        }
        s.face(b, .right) { blade(s, 0.16, 0.18, 0.10, 0.42, c.ink, c.lit(c.second, day: 0.4), 4) }
        s.pot(c, -0.34, 0.035, 0.28, 1.5)
        s.at(0.33, 0.035, 0.30, yaw: -0.3) { s.box(0.11, 0.17, 0.02, 0, 0, 0, c.ink, bevel: 0.003); s.sign(0, 0.02, 0.09, 0.13, c.second, c.main, strokes: 2) }
    }

    private static func neonTower(_ s: IsleSculptor, _ c: IslePalette) {
        street(s, c, .single)
        let b = s.block(0.56, 1.36, 0.50, -0.06, 0.035, -0.12, c.main)
        let neons = [c.lit(c.second, day: 0.35), c.lit(c.accent, day: 0.35), c.lit(IslePaint(0.98, 0.80, 0.30), day: 0.35), c.lit(IslePaint(0.66, 0.50, 0.98), day: 0.35), c.lit(IslePaint(0.40, 0.88, 0.60), day: 0.35)]
        for side in IsleSide.allCases {
            s.face(b, side) {
                let w = b.width(side)
                for lvl in 0..<6 {
                    let y: Float = 0.24 + Float(lvl) * 0.185
                    s.box(w - 0.06, 0.115, 0.010, 0, y, 0, c.ink, bevel: 0)
                    for k in 0..<4 where (lvl * 3 + k * 2 + (side == .right ? 1 : 0)) % 5 != 0 { s.box((w - 0.10) / 4, 0.095, 0.016, (w - 0.08) * ((Float(k) + 0.5) / 4 - 0.5), y + 0.010, 0, c.window.shade(Float((lvl + k) % 3) * 0.1 - 0.1), bevel: 0) }
                    s.box(w + 0.012, 0.016, 0.022, 0, y - 0.032, 0, c.main.shade(0.18), bevel: 0)
                }
            }
        }
        s.face(b) {
            s.slidingDoor(c, 0.10, 0.20, 0.16, frame: neons[1])
            s.awning(0.10, 0.205, 0.30, 0.10, c.second, c.white, drop: 0.03)
            s.box(0.16, 0.13, 0.014, -0.16, 0.03, 0, c.window, bevel: 0)
            for (i, y) in [Float(0.22), 0.405, 0.60, 0.78, 0.96].enumerated() { if i % 2 == 0 { s.at(-0.06, 0, 0.012) { s.sign(0, y - 0.002, 0.38, 0.072, neons[i].shade(-0.55), neons[i], strokes: 5) } } }
        }
        s.face(b, .right) {
            blade(s, 0.17, 0.30, 0.11, 0.34, c.ink, neons[0], 3)
            blade(s, 0.17, 0.68, 0.11, 0.25, c.ink, neons[2], 2)
            blade(s, 0.17, 0.97, 0.11, 0.30, c.ink, neons[1], 3)
        }
        s.face(b, .left) { blade(s, -0.17, 0.42, 0.08, 0.50, c.ink, neons[3], 4) }
        // 屋頂：大廣告、水塔、空調
        s.parapet(b, c.main.shade(0.18), floor: c.slate, h: 0.05)
        s.cyl(0.078, 0.15, 0.10, b.top + 0.07, -0.25, c.steel, seg: 14)
        s.cone(0.085, 0.01, 0.05, 0.10, b.top + 0.22, -0.25, c.steel.shade(-0.15), seg: 14)
        for (x, z) in [(Float(0.05), Float(-0.29)), (0.15, -0.29), (0.05, -0.21), (0.15, -0.21)] { s.cyl(0.008, 0.07, x, b.top + 0.005, z, c.iron, seg: 5) }
        for x in [Float(-0.26), 0.0] { s.box(0.016, 0.10, 0.016, x, b.top + 0.01, 0.04, c.iron, bevel: 0) }
        s.box(0.36, 0.20, 0.03, -0.13, b.top + 0.10, 0.04, c.ink, bevel: 0.004)
        s.at(-0.13, b.top + 0.10, 0.058) { s.ring(0.066, 0.011, -0.085, 0.10, 0, neons[0], seg: 20); s.star(0.045, -0.085, 0.10, 0, neons[2], thick: 0.008); s.box(0.13, 0.022, 0.008, 0.075, 0.125, 0, neons[1], bevel: 0); s.box(0.13, 0.022, 0.008, 0.075, 0.080, 0, neons[1], bevel: 0); s.box(0.08, 0.022, 0.008, 0.05, 0.035, 0, neons[4], bevel: 0) }
        vending(s, c, 0.34, -0.25, c.second, 1)
        s.lamp(c, 0.38, 0.035, 0.36, h: 0.36)
        for i in 0..<3 { s.box(0.05, 0.16, 0.014, -0.36 + Float(i) * 0.065, 0.035, 0.24, neons[i], bevel: 0.003) }
    }

    private static func scrambleCrossing(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, IslePaint(0.34, 0.37, 0.43))
        let neons = [c.lit(c.second, day: 0.4), c.lit(c.accent, day: 0.4), c.lit(IslePaint(0.98, 0.80, 0.30), day: 0.4), c.lit(IslePaint(0.60, 0.52, 0.98), day: 0.4)]
        // 左後大樓：弧形巨幕
        s.box(1.04, 0.045, 0.92, -0.42, 0.030, -0.47, c.stone, bevel: 0.004)
        let a = s.block(0.78, 1.34, 0.62, -0.48, 0.070, -0.54, c.main)
        for side in IsleSide.allCases { s.face(a, side) { for lvl in 0..<8 { s.box(a.width(side) - 0.05, 0.075, 0.012, 0, 0.27 + Float(lvl) * 0.13, 0, lvl % 3 == 1 ? c.window : c.window.shade(-0.18), bevel: 0) } } }
        s.face(a) {
            s.box(0.66, 0.58, 0.05, 0, 0.62, 0, c.ink, bevel: 0.006)
            // 畫面：落日與海
            s.at(0, 0.64, 0.026) {
                s.box(0.62, 0.54, 0.010, 0, 0, 0, c.lit(IslePaint(0.50, 0.38, 0.86), day: 0.3), bevel: 0)
                s.box(0.62, 0.30, 0.013, 0, 0, 0, c.lit(IslePaint(0.96, 0.50, 0.66), day: 0.3), bevel: 0)
                s.disc(0.13, 0.016, 0, 0.27, -0.006, c.lit(IslePaint(1, 0.84, 0.42), day: 0.45), seg: 24)
                s.box(0.62, 0.17, 0.018, 0, 0, 0, c.lit(IslePaint(0.18, 0.46, 0.78), day: 0.3), bevel: 0)
                for i in 0..<4 { s.box(0.20 - Float(i) * 0.03, 0.012, 0.021, Float(i % 2) * 0.03, 0.135 - Float(i) * 0.034, 0, c.lit(IslePaint(1, 0.84, 0.42), day: 0.4), bevel: 0) }
            }
            s.slidingDoor(c, 0, 0.30, 0.19, frame: neons[0])
            s.sign(0, 0.46, 0.58, 0.11, c.ink, neons[1], strokes: 6)
        }
        s.parapet(a, c.main.shade(0.2), floor: c.slate, h: 0.05)
        s.at(-0.48, a.top + 0.02, -0.54) { s.cyl(0.20, 0.10, 0, 0, 0, c.steel, seg: 20); s.cyl(0.008, 0.36, 0, 0.10, 0, c.iron, seg: 5); s.ball(0.018, 0, 0.47, 0, c.lit(c.vermilion, day: 0.4), seg: 7); s.ring(0.205, 0.012, 0, 0.06, 0, neons[0], flat: true, seg: 24) }
        // 右後大樓
        s.box(0.72, 0.045, 0.72, 0.56, 0.030, -0.57, c.stone, bevel: 0.004)
        let b = s.block(0.54, 0.96, 0.50, 0.60, 0.070, -0.62, c.cream.shade(-0.12))
        s.windows(b, c, cols: 3, rows: 5, w: 0.12, h: 0.10, base: 0.24, step: 0.14, .plain, skip: [])
        s.face(b) { s.slidingDoor(c, 0, 0.24, 0.17, frame: neons[1]); s.sign(0, 0.185, 0.46, 0.050, c.accent, c.white, strokes: 6) }
        s.face(b, .right) { blade(s, 0.16, 0.26, 0.11, 0.56, c.ink, neons[2], 4) }
        s.face(b, .left) { blade(s, -0.17, 0.30, 0.08, 0.36, c.ink, neons[0], 3) }
        s.parapet(b, c.cream.shade(-0.2), floor: c.slate, h: 0.04)
        s.box(0.40, 0.16, 0.03, 0.60, b.top + 0.05, -0.50, c.ink, bevel: 0.004)
        s.at(0.60, b.top + 0.05, -0.484) { s.sign(0, 0.01, 0.37, 0.14, c.ink, neons[3], out: 0.006, strokes: 4) }
        for x in [Float(0.46), 0.74] { s.box(0.014, 0.05, 0.014, x, b.top + 0.005, -0.50, c.iron, bevel: 0) }
        // 斑馬線：四邊與對角
        for i in 0..<9 { let t: Float = -0.72 + Float(i) * 0.18; s.box(0.085, 0.004, 0.17, t, 0.034, 0.84, c.white, bevel: 0); s.box(0.085, 0.004, 0.15, t, 0.034, 0.10, c.white, bevel: 0) }
        for k in [Float(-1), 1] { for i in 0..<7 { let t: Float = -0.45 + Float(i) * 0.15; s.at(t * 1.2, 0.034, 0.47 + t * 0.52 * k, yaw: -k * 0.41) { s.box(0.075, 0.0035, 0.13, 0, 0, 0, c.white, bevel: 0) } } }
        // 行人
        let coats = [c.vermilion, c.second, c.gold, c.accent, c.white, IslePaint(0.40, 0.70, 0.50), IslePaint(0.60, 0.52, 0.98), c.ink]
        for (i, p) in [(Float(-0.40), Float(0.30)), (-0.18, 0.42), (0.06, 0.48), (0.24, 0.60), (0.46, 0.34), (-0.52, 0.66), (0.60, 0.72), (-0.06, 0.70)].enumerated() {
            s.cone(0.028, 0.018, 0.085, p.0, 0.036, p.1, coats[i], seg: 8)
            s.ball(0.022, p.0, 0.140, p.1, IslePaint(0.99, 0.86, 0.74), seg: 8)
            s.ball(0.0235, p.0, 0.147, p.1 - 0.004, i % 2 == 0 ? c.ink : c.wood, seg: 8)
            if i % 3 == 0 { s.parasol(p.0 + 0.02, 0.18, p.1, 0.075, 0.035, coats[(i + 2) % 8], coats[(i + 2) % 8].shade(0.3)); s.cyl(0.003, 0.12, p.0 + 0.02, 0.075, p.1, c.iron, seg: 4) }
        }
        for (x, z) in [(Float(-0.88), Float(0.02)), (0.88, 0.02), (-0.88, 0.90)] {
            s.cyl(0.011, 0.42, x, 0.032, z, c.iron, seg: 7)
            s.box(0.045, 0.11, 0.045, x, 0.36, z, c.ink, bevel: 0.004)
            s.ball(0.014, x, 0.44, z + 0.020, c.vermilion, seg: 6)
            s.ball(0.014, x, 0.390, z + 0.020, c.lit(IslePaint(0.34, 0.90, 0.60), day: 0.5), seg: 6)
        }
    }
}
