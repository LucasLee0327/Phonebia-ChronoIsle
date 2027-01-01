import Foundation

/// 書頁之間：墨水、鉛筆與翻頁的聲音。
extension IsleSeriesArt {
    static let folio: [IsleSeriesArt] = [
        IsleSeriesArt(.folio, "used_bookshop", "舊書店", .ed1Common, .single, "#3F6B5C", "#F4E6C8", "#D9844A", "有人在第七十三頁，留了一朵壓花", usedBookshop),
        IsleSeriesArt(.folio, "open_book", "攤開的大書", .ed1Common, .single, "#FBF5E6", "#B5452F", "#3E7CB1", "故事從左邊的山，走到右邊的海", openBook),
        IsleSeriesArt(.folio, "pencil_tower", "鉛筆高塔", .ed1Common, .single, "#F6B93B", "#F7E3C0", "#E58E9B", "寫錯了也沒關係，另一頭有橡皮擦", pencilTower),
        IsleSeriesArt(.folio, "typewriter_studio", "打字機工作室", .ed1Common, .single, "#4D8C8A", "#F4E6C8", "#E5644E", "叮。換行。再寫一句", typewriter),
        IsleSeriesArt(.folio, "desk_lamp", "深夜檯燈", .ed1Common, .single, "#D9533F", "#F4E6C8", "#FFD97A", "只照亮眼前這一頁，就很夠了", deskLamp),
        IsleSeriesArt(.folio, "chess_garden", "棋盤花園", .ed2Craft, .single, "#F3E8D2", "#3B3F4C", "#7FAE6B", "想三步，再走一步", chessGarden),
        IsleSeriesArt(.folio, "ink_fountain", "墨水噴泉", .ed2Craft, .single, "#2B3A67", "#E9DCC0", "#D9A441", "靈感枯竭的人，都會來這裡坐一下", inkFountain),
        IsleSeriesArt(.folio, "brick_school", "紅磚小學", .ed2Craft, .duo, "#B65A42", "#F4E6C8", "#3F6B5C", "下課鐘響，才是一天最重要的事", brickSchool),
        IsleSeriesArt(.folio, "piano_pavilion", "鋼琴廳", .ed2Craft, .duo, "#23252E", "#FBF5E6", "#C9A14A", "練了一千遍，聽起來才像第一次", pianoPavilion),
        IsleSeriesArt(.folio, "curio_museum", "奇珍博物館", .ed3Landmark, .block, "#EADFC8", "#5E7F73", "#D9A441", "恐龍等了六千萬年，你可以慢慢看", curioMuseum),
        IsleSeriesArt(.folio, "grand_library", "穹頂圖書館", .ed4Wonder, .square, "#F1E7D3", "#3E6E8E", "#D9A441", "一百萬本書，和一種安靜", grandLibrary),
    ]

    private static let spines: [IslePaint] = [IslePaint(0.78, 0.32, 0.26), IslePaint(0.24, 0.46, 0.60), IslePaint(0.90, 0.68, 0.30), IslePaint(0.34, 0.54, 0.42), IslePaint(0.52, 0.36, 0.58), IslePaint(0.93, 0.87, 0.74)]

    /// 一疊平放的書，由下往上略為錯開。
    private static func stack(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ count: Int, _ w: Float, _ d: Float, _ t: Float, seed: Int = 0) {
        for i in 0..<count { let p = spines[(i + seed) % 6], k = 1 - IsleScenery.noise(i, seed + 4) * 0.16
            s.at(x, y + Float(i) * t, z, yaw: (IsleScenery.noise(i, seed) - 0.5) * 0.5) { s.box(w * k, t * 0.16, d * k, 0, 0, 0, p, bevel: 0); s.box(w * k, t * 0.16, d * k, 0, t * 0.84, 0, p, bevel: 0); s.box(w * k * 0.94, t * 0.68, d * k * 0.95, w * 0.02, t * 0.16, 0, IslePaint(0.97, 0.94, 0.86), bevel: 0); s.box(w * 0.05, t, d * k, -w * k / 2, 0, 0, p, bevel: 0) } }
    }

    private static func usedBookshop(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.1))
        let b = s.block(0.66, 0.62, 0.46, -0.02, 0.034, -0.16, c.second)
        s.face(b) {
            s.box(0.68, 0.30, 0.030, 0, 0, 0, c.main, bevel: 0); s.box(0.70, 0.022, 0.055, 0, 0.30, 0, c.main.shade(-0.2), bevel: 0.003)
            s.box(0.30, 0.19, 0.034, -0.15, 0.055, 0, c.accent, bevel: 0); s.box(0.27, 0.165, 0.038, -0.15, 0.068, 0, c.window, bevel: 0); for i in 0..<9 { s.box(0.022, 0.055 + Float((i * 3) % 4) * 0.014, 0.006, -0.262 + Float(i) * 0.028, 0.070, 0.021, spines[i % 6], bevel: 0) }
            s.at(0, 0, 0.012) { s.door(c, 0.15, 0.13, 0.22, c.accent); s.sign(0, 0.240, 0.52, 0.048, c.main.shade(-0.25), c.second, strokes: 5) }
            for x in [Float(-0.17), 0.17] { s.window(c, x, 0.38, 0.13, 0.15, .shutters, frame: c.main.shade(0.2)) }
        }
        s.windows(b, c, cols: 2, rows: 2, w: 0.11, h: 0.14, base: 0.10, step: 0.28, .cross, sides: [.right, .left, .back], frame: c.main)
        s.gableRoof(b, 0.20, c.accent.shade(-0.25), wall: c.second, over: 0.05, ribs: 8); s.chimney(0.18, 0.72, -0.26, c.brick, h: 0.17)
        // 屋頂上倒扣的書當招牌
        s.face(b, .right) { s.rod(V3(0.12, 0.44, 0), V3(0.12, 0.44, 0.14), 0.007, c.ink); s.at(0.12, 0.32, 0.085, yaw: .pi / 2) { s.box(0.10, 0.10, 0.030, 0, 0, 0, spines[0], bevel: 0.003); s.box(0.085, 0.104, 0.022, 0.010, -0.002, 0, c.white, bevel: 0) } }
        // 書車與書堆
        for (i, x) in [Float(-0.27), -0.08].enumerated() { s.at(x, 0.034, 0.24) { s.box(0.16, 0.022, 0.12, 0, 0.06, 0, c.wood, bevel: 0.002); s.box(0.16, 0.05, 0.010, 0, 0.082, -0.055, c.wood, bevel: 0); for k in [Float(-0.07), 0.07] { for z in [Float(-0.05), 0.05] { s.box(0.012, 0.06, 0.012, k, 0, z, c.wood, bevel: 0) } }; for k in 0..<7 { s.box(0.017, 0.060 + Float((k + i) % 3) * 0.010, 0.080, -0.062 + Float(k) * 0.0205, 0.082, 0.004, spines[(k + i * 2) % 6], bevel: 0) } } }
        stack(s, 0.30, 0.034, 0.26, 6, 0.12, 0.09, 0.022); s.at(0.30, 0.166, 0.26) { let cat = IslePaint(0.93, 0.70, 0.42); s.ball(0.040, 0, 0.022, 0, cat, sx: 1.25, sy: 0.7, seg: 10); s.ball(0.025, 0.042, 0.038, 0.016, cat, seg: 9); for e in [Float(-0.012), 0.012] { s.cone(0.008, 0.001, 0.018, 0.042 + e, 0.057, 0.014, cat, seg: 4) } }
        s.lamp(c, -0.39, 0.034, 0.10, h: 0.38); s.pot(c, 0.38, 0.034, -0.06, 1.6)
    }

    private static func openBook(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let y: Float = 0.034
        s.box(0.82, 0.016, 0.62, 0, y, 0.02, c.second, bevel: 0.004); s.box(0.05, 0.030, 0.62, 0, y, 0.02, c.second.shade(-0.15), bevel: 0.006)
        // 兩邊隆起的書頁
        for side in [Float(-1), 1] { let n = 9
            func h(_ t: Float) -> Float { 0.030 + 0.085 * sin(min(1, t * 1.15 + 0.12) * .pi * 0.5) * (1 - t * 0.55) }
            for i in 0..<n { let t0 = Float(i) / Float(n), t1 = Float(i + 1) / Float(n), x0 = side * 0.385 * t0, x1 = side * 0.385 * t1, a = y + 0.016 + h(t0), b = y + 0.016 + h(t1), f: Float = 0.31, k: Float = -0.27, low = y + 0.016, page = c.main.shade(side < 0 ? 0 : 0.1)
                let top = [V3(x0, a, f), V3(x1, b, f), V3(x1, b, k), V3(x0, a, k)], front = [V3(x0, low, f), V3(x1, low, f), V3(x1, b, f), V3(x0, a, f)], back = [V3(x1, low, k), V3(x0, low, k), V3(x0, a, k), V3(x1, b, k)]
                s.polygon(side > 0 ? top : top.reversed(), page); s.polygon(side > 0 ? front : front.reversed(), c.main.shade(-0.10)); s.polygon(side > 0 ? back : back.reversed(), c.main.shade(-0.12))
                if i == n - 1 { let e = [V3(x1, low, f), V3(x1, low, k), V3(x1, b, k), V3(x1, b, f)]; s.polygon(side > 0 ? e : e.reversed(), c.main.shade(-0.08)) } }
            for r in 0..<5 { s.box(0.24, 0.003, 0.010, side * 0.22, y + 0.117, 0.27 - Float(r) * 0.036, c.main.shade(-0.02), bevel: 0) } }
        // 左頁立起來的山與城堡、右頁的海與帆船
        let paper = y + 0.105
        for (x, z, r, hh, p) in [(Float(-0.26), Float(-0.12), Float(0.10), Float(0.26), c.leaf.shade(-0.1)), (-0.14, -0.16, 0.09, 0.20, c.leaf.shade(0.06)), (-0.30, 0.0, 0.07, 0.15, c.leaf.shade(0.16))] { s.cone(r, 0.004, hh, x, paper, z, p, seg: 7); s.cone(r * 0.38, 0.003, hh * 0.38, x, paper + hh * 0.635, z, c.white, seg: 7) }
        s.box(0.090, 0.10, 0.07, -0.12, paper, 0.03, c.cream.shade(-0.06), bevel: 0.003); for x in [Float(-0.165), -0.075] { s.cyl(0.020, 0.14, x, paper, 0.03, c.cream.shade(-0.06), seg: 9); s.cone(0.028, 0.002, 0.06, x, paper + 0.14, 0.03, c.second, seg: 9) }; s.at(-0.12, paper, 0.066) { s.box(0.026, 0.045, 0.004, 0, 0, 0, c.darkWood, bevel: 0) }
        s.box(0.28, 0.012, 0.34, 0.21, paper - 0.012, -0.06, c.accent.finished(.gloss), bevel: 0.003); for i in 0..<5 { s.box(0.06, 0.004, 0.010, 0.13 + Float(i % 3) * 0.07, paper, -0.19 + Float(i) * 0.06, c.white, bevel: 0) }
        s.at(0.20, paper - 0.006, -0.04, yaw: 0.5) { s.hull(0.17, 0.060, 0.045, c.second, deck: c.wood.shade(0.3), stern: 0.7); s.cyl(0.005, 0.24, 0, 0.04, 0, c.wood, seg: 5); let m = [V3(0.008, 0.07, 0), V3(0.085, 0.075, 0), V3(0.008, 0.26, 0)], n = [V3(-0.008, 0.07, 0), V3(-0.008, 0.23, 0), V3(-0.070, 0.075, 0)]; for t in [m, n] { s.polygon(t, c.white); s.polygon(t.reversed(), c.white) } }
        s.ball(0.028, 0.32, paper - 0.008, 0.10, c.sand, sy: 0.6, seg: 8); IsleScenery.palm(s, 0.32, paper, 0.10, 0.20, lean: V3(0, 0, 0))
        s.box(0.030, 0.004, 0.34, 0.012, y + 0.060, 0.20, c.accent, bevel: 0); s.box(0.030, 0.045, 0.004, 0.012, y + 0.018, 0.372, c.accent, bevel: 0)
        // 讀書的小人、羽毛筆
        s.at(0.10, y + 0.118, 0.22, yaw: 0.4) { s.cone(0.032, 0.022, 0.060, 0, 0, 0, c.gold.finished(.matte), seg: 9); s.ball(0.025, 0, 0.082, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.027, 0, 0.090, -0.005, c.darkWood, seg: 9); s.box(0.050, 0.004, 0.034, 0, 0.032, 0.040, c.second, bevel: 0); for e in [Float(-0.014), 0.014] { s.rod(V3(e, 0.01, 0.02), V3(e, 0.006, 0.060), 0.010, c.ink) } }
        IsleScenery.flowers(s, -0.34, 0.034, 0.37, c.pink); IsleScenery.flowers(s, 0.34, 0.034, -0.36, c.white); s.bush(c, -0.40, 0.034, -0.40, 0.045)
    }

    private static func pencilTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let x: Float = -0.04, z: Float = -0.08
        // 橡皮擦在下、筆尖朝上
        s.cyl(0.155, 0.10, x, 0.034, z, c.accent, seg: 24); s.cyl(0.162, 0.10, x, 0.130, z, c.gold, seg: 24); for i in 0..<4 { s.ring(0.163, 0.006, x, 0.142 + Float(i) * 0.025, z, c.gold.shade(-0.2), flat: true, seg: 24) }
        s.at(x, 0.23, z, yaw: .pi / 6) { s.cyl(0.160, 0.80, 0, 0, 0, c.main, seg: 6) }
        for i in 0..<6 where i % 2 == 0 { s.at(x, 0.23, z, yaw: Float(i) * .pi / 3) { s.box(0.120, 0.80, 0.008, 0, 0, 0.1365, c.main.shade(0.16), bevel: 0) } }
        s.cone(0.160, 0.055, 0.28, x, 1.03, z, c.second, seg: 18); for i in 0..<6 { let a = Float(i) / 6 * 2 * .pi; s.ball(0.040, x + cos(a) * 0.126, 1.042, z + sin(a) * 0.126, c.main, sy: 0.7, seg: 8) }; s.cone(0.0555, 0.004, 0.14, x, 1.31, z, c.ink, seg: 14)
        // 門、窗、陽台、螺旋外梯
        s.at(x, 0.034, z) { s.at(0, 0, 0.158) { s.box(0.12, 0.17, 0.03, 0, 0, 0, c.white, bevel: 0); s.disc(0.06, 0.03, 0, 0.17, -0.015, c.white, seg: 14); s.box(0.09, 0.16, 0.040, 0, 0, 0, c.wood, bevel: 0); s.disc(0.045, 0.040, 0, 0.16, -0.020, c.wood, seg: 14) } }
        for (k, y) in [(0, Float(0.34)), (1, 0.48), (2, 0.62), (3, 0.76), (0, 0.66), (5, 0.52), (4, 0.40), (5, 0.84), (1, 0.84)] { s.at(x, y, z, yaw: Float(k) * .pi / 3) { s.at(0, 0, 0.1405) { s.disc(0.034, 0.012, 0, 0, -0.002, c.white, seg: 14); s.disc(0.025, 0.016, 0, 0, -0.002, c.window, seg: 14) } } }
        s.at(x, 0.94, z) { s.ring(0.185, 0.012, 0, 0, 0, c.wood, flat: true, seg: 24); s.cyl(0.185, 0.012, 0, -0.008, 0, c.wood.shade(0.2), seg: 18); for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi; s.cyl(0.005, 0.06, cos(a) * 0.178, 0, sin(a) * 0.178, c.white, seg: 4) }; s.ring(0.178, 0.006, 0, 0.060, 0, c.white, flat: true, seg: 24) }
        // 紙張、削鉛筆機小屋、橡皮屑
        s.at(0.22, 0.036, 0.26, yaw: 0.25) { s.box(0.26, 0.006, 0.20, 0, 0, 0, c.white, bevel: 0); for r in 0..<4 { s.box(0.20 - Float(r % 2) * 0.05, 0.003, 0.008, -Float(r % 2) * 0.02, 0.006, -0.06 + Float(r) * 0.036, c.ink.shade(0.3), bevel: 0) } }
        s.at(0.30, 0.034, -0.24, yaw: -0.3) { s.prism([(-0.07, 0), (0.07, 0), (0.055, 0.13), (-0.055, 0.13)], from: -0.085, to: 0.085, IslePaint(0.40, 0.62, 0.80)); s.at(0.086, 0.065, 0, yaw: .pi / 2) { s.disc(0.036, 0.004, 0, 0, 0, c.ink, seg: 14) }; s.box(0.12, 0.010, 0.045, 0, 0.130, 0, c.steel, bevel: 0); s.ball(0.010, 0, 0.145, 0, c.ink, seg: 6) }
        for (px, pz, a) in [(Float(0.18), Float(-0.34), Float(0.3)), (0.38, -0.10, 1.4)] { s.at(px, 0.046, pz, yaw: a) { s.ring(0.036, 0.010, 0, 0, 0, c.second.shade(-0.1), flat: true, seg: 12); s.ring(0.038, 0.005, 0, 0.010, 0, c.main, flat: true, seg: 12) } }
        s.bush(c, -0.36, 0.034, 0.30, 0.065, flower: c.pink); IsleScenery.flowers(s, -0.20, 0.034, 0.36, c.white); s.bush(c, -0.38, 0.034, -0.36, 0.055)
    }

    private static func typewriter(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.wood.shade(0.35))
        for i in 0..<5 { s.box(0.92, 0.003, 0.006, 0, 0.034, -0.36 + Float(i) * 0.18, c.wood.shade(0.1), bevel: 0) }
        let y: Float = 0.040
        // 機身：前低後高
        s.prism([(0.33, y), (0.34, y + 0.07), (0.05, y + 0.155), (0.02, y + 0.27), (-0.22, y + 0.27), (-0.28, y + 0.16), (-0.28, y)], from: -0.34, to: 0.34, c.main)
        for side in [Float(-1), 1] { s.prism([(0.35, y - 0.004), (0.36, y + 0.085), (0.06, y + 0.172), (0.03, y + 0.285), (-0.23, y + 0.285), (-0.295, y + 0.17), (-0.295, y - 0.004)], from: side > 0 ? 0.325 : -0.355, to: side > 0 ? 0.355 : -0.325, c.main.shade(-0.14)) }
        // 鍵盤
        for r in 0..<4 { for k in 0..<(9 - r % 2) { let t = Float(r) / 3, x: Float = -0.245 + Float(k) * 0.061 + Float(r % 2) * 0.030, z: Float = 0.295 - t * 0.205, h = y + 0.085 + t * 0.060; s.cyl(0.006, 0.030, x, h - 0.008, z, c.steel, seg: 5); s.cyl(0.024, 0.012, x, h + 0.020, z, r == 1 && k == 4 ? c.accent : c.second, seg: 11); s.cyl(0.017, 0.003, x, h + 0.032, z, r == 1 && k == 4 ? c.accent.shade(0.3) : c.white, seg: 9) } }
        s.box(0.28, 0.018, 0.030, 0, y + 0.088, 0.334, c.second, bevel: 0.005)
        // 字鎚窗、滾筒、稿紙
        s.at(0, y + 0.165, 0.045, pitch: 0) { for i in 0..<9 { let a = Float(i - 4) * 0.20; s.rod(V3(sin(a) * 0.04, 0.0, 0.0), V3(sin(a) * 0.11, 0.055 + cos(a) * 0.03, -0.012), 0.005, c.steel, seg: 4) } }
        s.rod(V3(-0.38, y + 0.325, -0.10), V3(0.38, y + 0.325, -0.10), 0.046, c.ink, seg: 18); for k in [Float(-1), 1] { s.rod(V3(k * 0.37, y + 0.325, -0.10), V3(k * 0.41, y + 0.325, -0.10), 0.034, c.accent, seg: 12); s.box(0.035, 0.07, 0.10, k * 0.30, y + 0.268, -0.10, c.steel, bevel: 0.004) }
        s.rod(V3(-0.36, y + 0.345, -0.08), V3(-0.41, y + 0.41, 0.0), 0.009, c.steel); s.at(0, y + 0.350, -0.130, pitch: -0.16) { s.box(0.42, 0.42, 0.008, 0, 0, 0, c.white, bevel: 0); for r in 0..<7 { s.box(0.33 - Float((r * 3) % 4) * 0.05, 0.010, 0.012, -Float((r * 3) % 4) * 0.025, 0.060 + Float(r) * 0.045, 0, c.ink.shade(0.25), bevel: 0) }; s.box(0.10, 0.022, 0.012, 0, 0.375, 0, c.accent, bevel: 0)
            // 稿紙上開了扇小窗
            s.at(0.12, 0.055, 0.004) { s.window(c, 0, 0, 0.07, 0.07, .cross, frame: c.accent) } }
        s.at(-0.16, y + 0.270, 0.0) { s.box(0.09, 0.016, 0.05, 0, 0, 0, c.accent, bevel: 0.003) }
        // 側門與小樓梯、咖啡杯
        s.at(0.356, 0.034, -0.10, yaw: .pi / 2) { s.door(c, 0, 0.10, 0.16, c.accent, arch: true) }; s.at(-0.356, 0.034, -0.10, yaw: -.pi / 2) { s.window(c, 0, 0.08, 0.09, 0.09, .round, frame: c.second) }
        s.cyl(0.038, 0.055, 0.395, 0.036, 0.30, c.white, seg: 14); s.cyl(0.033, 0.004, 0.395, 0.090, 0.30, c.wood, seg: 12); s.ring(0.020, 0.005, 0.395, 0.062, 0.345, c.white, seg: 10); s.smoke(0.395, 0.14, 0.30)
        for (x, z) in [(Float(-0.41), Float(0.34)), (-0.37, 0.40)] { s.ball(0.030, x, 0.055, z, c.white, sy: 0.85, seg: 6) }
    }

    private static func deskLamp(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, IslePaint(0.44, 0.36, 0.34))
        let red = c.main.finished(.gloss)
        s.cyl(0.17, 0.035, -0.26, 0.034, -0.22, red, seg: 24); s.cyl(0.155, 0.012, -0.26, 0.068, -0.22, red.shade(0.12), seg: 24); s.cyl(0.020, 0.012, -0.18, 0.078, -0.14, c.gold, seg: 10)
        let a = V3(-0.26, 0.08, -0.22), b = V3(-0.36, 0.56, -0.27), d = V3(-0.02, 0.92, -0.08)
        for o in [V3(0.014, 0, -0.018), V3(-0.014, 0, 0.018)] { s.rod(a + o, b + o, 0.011, c.steel); s.rod(b + o, d + o, 0.011, c.steel) }; for p in [a + V3(0, 0.02, 0), b, d] { s.ball(0.034, p.x, p.y, p.z, red, seg: 11) }
        for i in 0..<9 { let t = Float(i) / 9 * 0.5 + 0.06, p = a + (b - a) * t; s.ball(0.016, p.x + 0.030, p.y, p.z + 0.02, c.steel, sy: 0.5, seg: 6) }
        s.at(0.02, 0.90, -0.05, yaw: 0.6, pitch: 0.38) { s.lathe([(0.205, -0.20), (0.185, -0.13), (0.12, -0.02), (0.052, 0.035), (0.045, 0.07), (0, 0.075)], 0, 0, 0, red, seg: 26); s.lathe([(0.112, -0.025), (0.178, -0.135), (0.198, -0.198)], 0, 0, 0, c.lit(c.accent, day: 0.5), seg: 26); s.ring(0.203, 0.008, 0, -0.200, 0, c.second, flat: true, seg: 28); s.ball(0.060, 0, -0.115, 0, c.lit(c.accent.shade(0.4), day: 0.8), seg: 12) }
        s.cone(0.34, 0.17, 0.62, 0.12, 0.085, 0.08, c.lit(c.accent, day: 0.25).faded(0.13), seg: 26)
        // 燈下的書桌風景
        s.at(0.12, 0.034, 0.14, yaw: -0.15) { s.box(0.36, 0.016, 0.26, 0, 0, 0, IslePaint(0.26, 0.42, 0.56), bevel: 0.003); for side in [Float(-1), 1] { s.at(side * 0.086, 0.016, 0, roll: side * 0.06) { s.box(0.165, 0.026, 0.24, 0, 0, 0, c.white, bevel: 0.006); for r in 0..<6 { s.box(0.115, 0.003, 0.007, 0, 0.026, -0.085 + Float(r) * 0.032, c.stone, bevel: 0) } } } }
        s.rod(V3(0.18, 0.082, 0.20), V3(0.34, 0.098, 0.08), 0.011, c.gold.finished(.matte), seg: 6); s.at(0.18, 0.082, 0.20) { s.ball(0.010, -0.004, -0.001, 0.003, c.ink, seg: 6) }
        stack(s, 0.32, 0.034, -0.28, 5, 0.19, 0.14, 0.036, seed: 2); s.cyl(0.040, 0.062, 0.32, 0.214, -0.28, c.second, seg: 14); s.smoke(0.32, 0.32, -0.28)
        s.at(-0.06, 0.078, 0.10, yaw: 0.5) { s.cone(0.028, 0.020, 0.055, 0, 0, 0, IslePaint(0.34, 0.54, 0.42), seg: 9); s.ball(0.023, 0, 0.073, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.cone(0.025, 0.004, 0.045, 0, 0.083, -0.004, IslePaint(0.34, 0.54, 0.42), seg: 9) }
        s.cyl(0.040, 0.085, -0.33, 0.034, 0.26, IslePaint(0.34, 0.54, 0.42), seg: 12); for i in 0..<4 { let t = Float(i) * 1.57; s.rod(V3(-0.33 + cos(t) * 0.015, 0.06, 0.26 + sin(t) * 0.015), V3(-0.33 + cos(t) * 0.035, 0.20 + Float(i % 2) * 0.03, 0.26 + sin(t) * 0.035), 0.008, spines[i], seg: 6) }
    }

    private static func chessGarden(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.accent)
        s.box(0.78, 0.022, 0.78, 0, 0.034, 0, c.wood, bevel: 0.006); let q: Float = 0.092, top: Float = 0.060
        for i in 0..<8 { for k in 0..<8 { s.box(q, 0.006, q, (Float(i) - 3.5) * q, 0.054, (Float(k) - 3.5) * q, (i + k) % 2 == 0 ? c.main : c.second, bevel: 0) } }
        func piece(_ i: Int, _ k: Int, _ kind: Int, _ white: Bool) { let p = (white ? c.main.shade(0.25) : c.second.shade(0.04)).finished(.gloss), x = (Float(i) - 3.5) * q, z = (Float(k) - 3.5) * q
            s.at(x, top, z) {
                switch kind {
                case 0: s.lathe([(0.034, 0), (0.034, 0.012), (0.016, 0.030), (0.014, 0.065), (0.024, 0.072), (0.012, 0.080)], 0, 0, 0, p, seg: 14); s.ball(0.022, 0, 0.096, 0, p, seg: 10)
                case 1: s.lathe([(0.042, 0), (0.042, 0.016), (0.028, 0.035), (0.026, 0.120), (0.038, 0.135), (0.038, 0.165)], 0, 0, 0, p, seg: 16); s.cyl(0.038, 0.004, 0, 0.162, 0, p, seg: 16); for j in 0..<5 { let a = Float(j) * 1.2566; s.box(0.018, 0.020, 0.014, cos(a) * 0.028, 0.164, sin(a) * 0.028, p, bevel: 0) }
                case 2: s.lathe([(0.042, 0), (0.042, 0.016), (0.022, 0.040), (0.018, 0.155), (0.034, 0.165), (0.016, 0.175)], 0, 0, 0, p, seg: 16); s.ball(0.029, 0, 0.205, 0, p, sy: 1.35, seg: 12); s.ball(0.009, 0, 0.250, 0, p, seg: 7)
                case 3: s.lathe([(0.042, 0), (0.042, 0.016), (0.026, 0.040)], 0, 0, 0, p, seg: 16); s.rod(V3(0, 0.030, -0.008), V3(0, 0.145, -0.004), 0.027, p, seg: 10); s.rod(V3(0, 0.150, -0.008), V3(0, 0.125, 0.048), 0.019, p, seg: 9); s.ball(0.029, 0, 0.150, -0.006, p, seg: 10); for e in [Float(-0.011), 0.011] { s.cone(0.008, 0.001, 0.028, e, 0.170, -0.010, p, seg: 5) }; for j in 0..<4 { s.ball(0.013, 0, 0.155 - Float(j) * 0.030, -0.034, p.shade(-0.12), seg: 6) }
                case 4: s.lathe([(0.046, 0), (0.046, 0.018), (0.024, 0.045), (0.020, 0.200), (0.038, 0.212), (0.026, 0.222), (0.040, 0.262)], 0, 0, 0, p, seg: 18); for j in 0..<7 { let a = Float(j) * 0.8976; s.ball(0.009, cos(a) * 0.037, 0.268, sin(a) * 0.037, c.gold, seg: 6) }; s.ball(0.016, 0, 0.272, 0, p, seg: 8)
                default: s.lathe([(0.046, 0), (0.046, 0.018), (0.026, 0.045), (0.022, 0.215), (0.040, 0.228), (0.028, 0.240), (0.038, 0.280), (0.010, 0.295)], 0, 0, 0, p, seg: 18); s.box(0.010, 0.045, 0.010, 0, 0.290, 0, c.gold, bevel: 0); s.box(0.030, 0.010, 0.010, 0, 0.312, 0, c.gold, bevel: 0)
                } } }
        for (i, k, kind) in [(0, 0, 1), (4, 0, 5), (3, 1, 4), (1, 2, 3), (5, 0, 2), (7, 0, 1), (0, 1, 0), (1, 1, 0), (5, 1, 0), (6, 2, 0), (4, 3, 0)] { piece(i, k, kind, false) }
        for (i, k, kind) in [(0, 7, 1), (4, 7, 5), (6, 4, 4), (5, 5, 3), (2, 7, 2), (7, 7, 1), (0, 6, 0), (2, 6, 0), (3, 4, 0), (6, 6, 0), (7, 5, 0)] { piece(i, k, kind, true) }
        for (x, z) in [(Float(-0.435), Float(-0.435)), (0.435, -0.435), (-0.435, 0.435), (0.435, 0.435)] { s.cone(0.038, 0.006, 0.15, x, 0.034, z, c.accent.shade(-0.25), seg: 9) }
    }

    private static func inkFountain(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.18))
        let ink = c.main.finished(.gloss)
        s.roundPond(0.36, 0, 0.034, 0, rim: c.second, water: ink, h: 0.075); s.ring(0.345, 0.014, 0, 0.112, 0, c.second.shade(0.2), flat: true, seg: 32); for i in 0..<12 { s.at(0, 0.045, 0, yaw: Float(i) / 12 * 2 * .pi) { s.box(0.10, 0.035, 0.010, 0, 0, 0.358, c.second.shade(-0.12), bevel: 0.002) } }
        for r in [Float(0.20), 0.27] { s.ring(r, 0.004, 0, 0.108, 0, ink.shade(0.25), flat: true, seg: 28) }
        // 墨水瓶
        s.cyl(0.17, 0.06, 0, 0.09, 0, c.second, seg: 8); s.box(0.25, 0.20, 0.25, 0, 0.145, 0, IslePaint(0.72, 0.84, 0.92, finish: .gloss), bevel: 0.035); s.box(0.256, 0.125, 0.256, 0, 0.150, 0, ink, bevel: 0.030); s.cyl(0.072, 0.045, 0, 0.340, 0, IslePaint(0.72, 0.84, 0.92, finish: .gloss), seg: 18); s.cyl(0.086, 0.022, 0, 0.382, 0, c.accent.finished(.metal), seg: 20); s.cyl(0.066, 0.005, 0, 0.402, 0, ink, seg: 16)
        for side in IsleSide.allCases { s.at(0, 0.18, 0, yaw: side.yaw) { s.at(0, 0, 0.128) { s.box(0.13, 0.07, 0.006, 0, 0, 0, c.second, bevel: 0); s.sign(0, 0.006, 0.11, 0.056, c.second, c.main, out: 0, strokes: 3) } } }
        // 溢出的墨水瀑布
        for i in 0..<4 { let a = Float(i) * .pi / 2 + .pi / 4; var last = V3(cos(a) * 0.070, 0.402, sin(a) * 0.070); for k in 1...8 { let t = Float(k) / 8, r: Float = 0.07 + t * 0.19, p = V3(cos(a) * r, 0.402 + 0.10 * t - 0.395 * t * t, sin(a) * r); s.rod(last, p, 0.013, ink.shade(0.12), seg: 7); last = p }; s.ball(0.030, last.x, 0.108, last.z, ink.shade(0.35), sy: 0.5, seg: 8) }
        // 羽毛筆
        s.at(0.01, 0.38, 0, roll: -0.32) { s.cyl(0.010, 0.62, 0, 0, 0, c.white, seg: 7); for i in 0..<14 { let t = Float(i) / 13, w: Float = 0.085 * sin(.pi * (0.16 + t * 0.80)); for side in [Float(-1), 1] { let y0: Float = 0.17 + t * 0.44, tri = [V3(0, y0, 0), V3(side * w, y0 + 0.050, 0.010), V3(0, y0 + 0.040, 0)]; let p = t > 0.75 ? c.accent : c.white.shade(Float(i % 2) * -0.07); s.polygon(tri, p); s.polygon(tri.reversed(), p) } } }
        for (x, z, yaw) in [(Float(-0.40), Float(0.40), Float(0.78)), (0.40, 0.40, -0.78)] { s.bench(c, x * 0.98, 0.034, z * 0.98, yaw: yaw, w: 0.16, c.wood) }; for (x, z) in [(Float(-0.41), Float(-0.41)), (0.41, -0.41)] { s.box(0.10, 0.06, 0.10, x, 0.034, z, c.second, bevel: 0.006); s.bush(c, x, 0.095, z, 0.045, flower: c.accent) }
    }

    private static func brickSchool(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass)
        s.box(1.20, 0.010, 0.34, 0.10, 0.032, 0.28, c.sand, bevel: 0)
        let b = s.block(1.60, 0.50, 0.42, 0, 0.034, -0.20, c.main), tower = s.block(0.34, 0.74, 0.50, 0, 0.034, -0.18, c.main)
        for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.014, 0.05, 0.014, 0, 0, 0, c.second, bevel: 0); s.box(b.width(side) + 0.014, 0.018, 0.014, 0, 0.25, 0, c.second, bevel: 0) } }
        s.face(b) { for r in 0..<2 { for k in [Float(-0.68), -0.49, -0.30, 0.30, 0.49, 0.68] { s.window(c, k, 0.085 + Float(r) * 0.215, 0.125, 0.13, .cross, frame: c.second) } } }
        s.windows(b, c, cols: 6, rows: 2, w: 0.14, h: 0.13, base: 0.085, step: 0.215, .cross, sides: [.back], frame: c.second); s.windows(b, c, cols: 2, rows: 2, w: 0.12, h: 0.13, base: 0.085, step: 0.215, .cross, sides: [.right, .left], frame: c.second)
        s.hipRoof(b, 0.18, c.slate, over: 0.05, top: 0.72)
        s.face(tower) { s.door(c, 0, 0.18, 0.22, c.accent, arch: true); s.sign(0, 0.285, 0.26, 0.055, c.second, c.accent, strokes: 4); s.window(c, 0, 0.37, 0.13, 0.13, .arch, frame: c.second); s.disc(0.066, 0.014, 0, 0.625, 0, c.second, seg: 20); s.disc(0.054, 0.019, 0, 0.625, 0, c.white, seg: 20); s.box(0.007, 0.040, 0.023, 0, 0.625, 0, c.ink, bevel: 0); s.box(0.030, 0.007, 0.023, 0.013, 0.622, 0, c.ink, bevel: 0) }
        s.box(0.39, 0.026, 0.55, 0, tower.top, -0.18, c.second, bevel: 0.004)
        for (x, z) in [(Float(-0.10), Float(-0.28)), (0.10, -0.28), (-0.10, -0.08), (0.10, -0.08)] { s.box(0.026, 0.13, 0.026, x, tower.top + 0.02, z, c.second, bevel: 0) }; s.lathe([(0.055, 0), (0.046, 0.016), (0.034, 0.060), (0.008, 0.078)], 0, tower.top + 0.055, -0.18, c.gold, seg: 14); s.hip(0.30, 0.17, 0.30, 0, tower.top + 0.145, -0.18, c.slate, topW: 0.05, topD: 0.05); s.cyl(0.006, 0.10, 0, tower.top + 0.30, -0.18, c.gold, seg: 5)
        // 操場：鞦韆、蹺蹺板、旗桿、跳房子
        s.cyl(0.008, 0.56, -0.56, 0.034, 0.24, c.steel, seg: 6); let cloth: [V3] = [V3(-0.55, 0.47, 0.24), V3(-0.38, 0.47, 0.26), V3(-0.38, 0.58, 0.26), V3(-0.55, 0.58, 0.24)]; s.polygon(cloth, c.vermilion); s.polygon(cloth.reversed(), c.vermilion)
        for x in [Float(0.40), 0.74] { for k in [Float(-0.055), 0.055] { s.rod(V3(x, 0.034, 0.28 + k), V3(x, 0.26, 0.28), 0.009, c.accent) } }; s.rod(V3(0.39, 0.26, 0.28), V3(0.75, 0.26, 0.28), 0.009, c.accent); for x in [Float(0.49), 0.65] { for e in [Float(-0.030), 0.030] { s.rod(V3(x + e, 0.26, 0.28), V3(x + e, 0.095, 0.28), 0.0025, c.steel, seg: 3) }; s.box(0.075, 0.010, 0.040, x, 0.088, 0.28, c.vermilion, bevel: 0) }
        s.cyl(0.018, 0.05, 0.12, 0.034, 0.34, c.accent, seg: 8); s.at(0.12, 0.088, 0.34, roll: 0.22) { s.box(0.32, 0.012, 0.045, 0, 0, 0, c.gold.finished(.matte), bevel: 0.002) }
        for i in 0..<5 { s.box(0.055, 0.003, 0.055, -0.36 + Float(i) * 0.062, 0.043, 0.30 + (i == 2 ? 0.032 : 0), c.white, bevel: 0); if i == 2 { s.box(0.055, 0.003, 0.055, -0.36 + Float(i) * 0.062, 0.043, 0.268, c.white, bevel: 0) } }
        for (x, z, p) in [(Float(-0.18), Float(0.26), c.vermilion), (0.28, 0.16, IslePaint(0.30, 0.54, 0.84)), (-0.02, 0.40, c.gold.finished(.matte))] { s.at(x, 0.042, z) { s.cone(0.024, 0.018, 0.060, 0, 0, 0, p, seg: 8); s.ball(0.021, 0, 0.076, 0, IslePaint(0.99, 0.86, 0.74), seg: 8); s.ball(0.0225, 0, 0.083, -0.003, c.ink, sy: 0.9, seg: 8) } }
        s.tree(c, -0.81, 0.034, 0.25, 1.05); s.tree(c, 0.84, 0.034, 0.34, 0.68); s.fence(V3(-0.70, 0.034, 0.44), V3(-0.30, 0.034, 0.44), 5, c.second, h: 0.08); s.fence(V3(0.30, 0.034, 0.44), V3(0.80, 0.034, 0.44), 6, c.second, h: 0.08)
    }

    private static func pianoPavilion(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.2))
        // 平台鋼琴造型的音樂廳：鍵盤朝正面左側，琴身向右延伸
        let black = c.main.finished(.gloss)
        func shape(_ k: Float) -> [(x: Float, z: Float)] { [(-0.66, -0.36), (-0.30, -0.37), (0.20, -0.36), (0.52, -0.31), (0.68, -0.20), (0.72, -0.06), (0.66, 0.06), (0.52, 0.13), (0.34, 0.16), (-0.10, 0.20), (-0.66, 0.20)].map { ($0.0 * k, $0.1 * k - (1 - k) * 0.08) } }
        s.plate(shape(1.04), 0.032, 0.022, c.second)
        s.plate(shape(0.90), 0.054, 0.20, IslePaint(0.52, 0.60, 0.66, finish: .gloss)); let rim = shape(0.905)
        for i in rim.indices where i != 9 && i != 0 && i != 1 { let a = rim[i], b = rim[(i + 1) % rim.count], n = max(1, Int(((a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z)).squareRoot() / 0.10)); for k in 0..<n { let t = Float(k) / Float(n), x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t; s.box(0.016, 0.20, 0.016, x, 0.054, z, c.accent, bevel: 0) } }
        s.plate(shape(1.0), 0.252, 0.15, black); s.plate(shape(1.01), 0.252, 0.014, c.accent); s.plate(shape(0.95), 0.396, 0.008, c.accent.shade(-0.1))
        for i in 0..<16 { let x: Float = -0.50 + Float(i) * 0.070; s.rod(V3(x, 0.409, -0.30), V3(x + 0.03, 0.409, 0.10 - max(0, Float(i) - 9) * 0.02), 0.0028, c.steel, seg: 3) }
        // 掀開的琴蓋
        let hinge: Float = -0.355, tilt: Float = 0.72
        let lid = shape(0.99).map { p -> V3 in let d = p.z - hinge; return V3(p.x, 0.410 + max(0, d) * sin(tilt), hinge + max(0, d) * cos(tilt)) }
        let inner = lid, outer = lid.map { $0 + V3(0, 0.014, -0.012) }
        s.polygon(inner, c.accent.shade(-0.25)); s.polygon(inner.reversed(), c.accent.shade(-0.25)); s.polygon(outer, black); s.polygon(outer.reversed(), black); for i in inner.indices { let j = (i + 1) % inner.count; let q = [inner[i], inner[j], outer[j], outer[i]]; s.polygon(q, black); s.polygon(q.reversed(), black) }
        s.rod(V3(0.34, 0.405, 0.06), V3(0.30, 0.655, -0.03), 0.009, black)
        // 鍵盤階梯
        s.box(0.60, 0.030, 0.16, -0.36, 0.252, 0.270, black, bevel: 0.004); for i in 0..<14 { s.box(0.038, 0.018, 0.135, -0.633 + Float(i) * 0.0420, 0.282, 0.272, c.white, bevel: 0.002) }; for i in 0..<13 where ![2, 6, 9].contains(i) { s.box(0.022, 0.014, 0.080, -0.612 + Float(i) * 0.0420, 0.300, 0.245, black, bevel: 0.002) }
        for x in [Float(-0.64), -0.08] { s.cone(0.022, 0.030, 0.20, x, 0.052, 0.29, black, seg: 10); s.box(0.034, 0.06, 0.16, x - (x < -0.3 ? 0.03 : -0.03), 0.252, 0.270, black, bevel: 0.004) }
        s.at(-0.36, 0.056, 0.170) { s.slidingDoor(c, 0, 0.20, 0.18, frame: c.accent) }; s.box(0.26, 0.006, 0.30, -0.36, 0.036, 0.33, c.vermilion, bevel: 0)
        // 琴椅、音符、樹
        s.box(0.19, 0.022, 0.10, 0.20, 0.100, 0.34, black, bevel: 0.006); s.box(0.18, 0.016, 0.09, 0.20, 0.120, 0.34, c.vermilion, bevel: 0.006); for x in [Float(0.13), 0.27] { for z in [Float(0.305), 0.375] { s.cyl(0.008, 0.07, x, 0.034, z, c.accent, seg: 6) } }
        for (x, z, h, k) in [(Float(0.50), Float(0.34), Float(0.16), Float(1)), (0.68, 0.30, 0.24, 1.15), (0.84, 0.36, 0.14, 0.9)] { s.cyl(0.005, h, x, 0.034, z, c.steel, seg: 4); s.at(x, h + 0.05, z) { s.ball(0.032 * k, 0, 0, 0, c.accent, sx: 1.25, sy: 0.9, sz: 0.6, seg: 10); s.box(0.009, 0.13 * k, 0.009, 0.034 * k, 0, 0, c.accent, bevel: 0); s.at(0.034 * k, 0.125 * k, 0, roll: -0.5) { s.box(0.050 * k, 0.018, 0.009, 0.022 * k, -0.01, 0, c.accent, bevel: 0) } } }
        s.tree(c, 0.84, 0.034, -0.34, 0.85); s.bush(c, -0.84, 0.034, -0.32, 0.065); s.bush(c, -0.84, 0.034, 0.36, 0.055, flower: c.pink); s.lamp(c, 0.00, 0.034, 0.42, h: 0.26)
    }

    private static func curioMuseum(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.grass); s.box(2.30, 0.010, 0.60, 0, 0.032, 0.56, c.stone.shade(0.2), bevel: 0)
        s.box(2.40, 0.060, 0.98, 0, 0.034, -0.36, c.main.shade(-0.1), bevel: 0.006)
        let hall = s.block(0.84, 0.66, 0.82, 0, 0.094, -0.36, c.main)
        for side in [Float(-1), 1] { let w = s.block(0.72, 0.46, 0.72, side * 0.78, 0.094, -0.38, c.main); s.windows(w, c, cols: 3, w: 0.12, h: 0.24, base: 0.11, .arch, sides: side > 0 ? [.front, .back, .right] : [.front, .back, .left], frame: c.main.shade(0.25)); s.parapet(w, c.main.shade(0.12), floor: c.second, h: 0.05); s.box(0.44, 0.075, 0.44, side * 0.78, w.top + 0.01, -0.38, c.main, bevel: 0.004); s.hip(0.42, 0.10, 0.42, side * 0.78, w.top + 0.085, -0.38, c.window.shade(0.1), topW: 0.1, topD: 0.1); for k in [Float(-0.33), 0.33] { s.face(w) { s.box(0.040, 0.44, 0.016, k, 0, 0, c.main.shade(0.18), bevel: 0) } } }
        s.windows(hall, c, cols: 3, w: 0.14, h: 0.26, base: 0.26, .arch, sides: [.back], frame: c.main.shade(0.25))
        s.box(0.90, 0.04, 0.88, 0, hall.top, -0.36, c.main.shade(0.15), bevel: 0.004); s.cyl(0.33, 0.12, 0, hall.top + 0.035, -0.40, c.main, seg: 28); for i in 0..<12 { s.at(0, hall.top + 0.055, -0.40, yaw: Float(i) / 12 * 2 * .pi) { s.at(0, 0, 0.327) { s.window(c, 0, 0, 0.055, 0.075, .arch, frame: c.accent) } } }; s.ball(0.33, 0, hall.top + 0.155, -0.40, c.second, sy: 0.82, from: 0.5, to: 1, seg: 28); for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi; for k in 0..<5 { let u = Float(k) / 5 * 1.45, v = Float(k + 1) / 5 * 1.45; s.rod(V3(cos(a) * cos(u) * 0.331, hall.top + 0.155 + sin(u) * 0.272, -0.40 + sin(a) * cos(u) * 0.331), V3(cos(a) * cos(v) * 0.331, hall.top + 0.155 + sin(v) * 0.272, -0.40 + sin(a) * cos(v) * 0.331), 0.006, c.second.shade(0.25), seg: 4) } }; s.cyl(0.055, 0.07, 0, hall.top + 0.42, -0.40, c.main, seg: 12); s.ball(0.055, 0, hall.top + 0.49, -0.40, c.accent, from: 0.5, to: 1, seg: 12); s.cyl(0.006, 0.09, 0, hall.top + 0.54, -0.40, c.gold, seg: 5)
        // 神廟式門廊
        s.steps(0, 0.25, 0.78, 0.06, 3, c.main.shade(-0.04), run: 0.05, y: 0.034); s.box(0.86, 0.060, 0.24, 0, 0.034, 0.14, c.main.shade(-0.06), bevel: 0.003); for i in 0..<6 { let x: Float = -0.365 + Float(i) * 0.146; s.cone(0.032, 0.026, 0.42, x, 0.094, 0.20, c.main.shade(0.2), seg: 12); s.box(0.078, 0.022, 0.078, x, 0.510, 0.20, c.main.shade(0.1), bevel: 0.002); s.box(0.076, 0.016, 0.076, x, 0.094, 0.20, c.main.shade(0.05), bevel: 0.002) }; s.box(0.88, 0.065, 0.22, 0, 0.532, 0.14, c.main.shade(0.1), bevel: 0.003); s.at(0, 0.536, 0.252) { s.sign(0, 0, 0.56, 0.055, c.main, c.ink, out: 0, strokes: 7) }; s.at(0, 0.597, 0.14) { s.prism([(-0.11, 0), (0.11, 0), (0.11, 0.014), (-0.11, 0.014)], from: -0.45, to: 0.45, c.main.shade(0.2)); s.polygon([V3(-0.44, 0.014, 0.09), V3(0.44, 0.014, 0.09), V3(0, 0.17, 0.09)], c.main.shade(-0.08)); for k in [Float(-1), 1] { let q = [V3(k * 0.46, 0.014, 0.115), V3(0, 0.185, 0.115), V3(0, 0.185, -0.115), V3(k * 0.46, 0.014, -0.115)]; s.polygon(k > 0 ? q : q.reversed(), c.second); s.rod(V3(k * 0.45, 0.020, 0.10), V3(0, 0.185, 0.10), 0.014, c.main.shade(0.2), seg: 5) }; s.at(0, 0.070, 0.092) { s.disc(0.036, 0.012, 0, 0, 0, c.accent, seg: 14) } }
        s.face(hall) { s.box(0.22, 0.30, 0.02, 0, 0, 0, c.accent, bevel: 0); s.box(0.19, 0.28, 0.026, 0, 0, 0, c.darkWood, bevel: 0); s.box(0.006, 0.28, 0.030, 0, 0, 0, c.gold, bevel: 0); for x in [Float(-0.28), 0.28] { s.box(0.11, 0.34, 0.014, x, 0.06, 0, x < 0 ? c.second : c.vermilion, bevel: 0) } }
        // 前庭：恐龍骨架
        s.box(0.80, 0.045, 0.28, -0.70, 0.034, 0.62, c.main.shade(-0.06), bevel: 0.006)
        s.at(-0.72, 0.079, 0.62) { let bone = c.white.shade(-0.04), spine: [V3] = [V3(-0.36, 0.11, 0), V3(-0.24, 0.16, 0), V3(-0.12, 0.205, 0), V3(0.0, 0.215, 0), V3(0.10, 0.215, 0), V3(0.18, 0.27, 0), V3(0.24, 0.36, 0), V3(0.285, 0.43, 0)]
            for i in 0..<(spine.count - 1) { s.rod(spine[i], spine[i + 1], 0.011, bone, seg: 6); for k in 0..<2 { let p = spine[i] + (spine[i + 1] - spine[i]) * (Float(k) / 2); s.ball(0.018, p.x, p.y, p.z, bone, seg: 6) } }
            for i in 0..<7 { let x: Float = -0.08 + Float(i) * 0.030, r: Float = 0.050 + 0.022 * sin(Float(i) / 6 * .pi); for side in [Float(-1), 1] { s.rod(V3(x, 0.208, 0), V3(x, 0.165, side * r), 0.005, bone, seg: 4); s.rod(V3(x, 0.165, side * r), V3(x + 0.006, 0.115, side * r * 0.45), 0.005, bone, seg: 4) } }
            for (x, side) in [(Float(-0.10), Float(-1)), (-0.10, 1), (0.10, -1), (0.10, 1)] { s.rod(V3(x, 0.19, side * 0.035), V3(x + 0.022, 0.10, side * 0.050), 0.011, bone); s.rod(V3(x + 0.022, 0.10, side * 0.050), V3(x, 0.008, side * 0.050), 0.010, bone); s.ball(0.016, x + 0.022, 0.10, side * 0.050, bone, seg: 6); s.box(0.045, 0.012, 0.026, x + 0.010, 0, side * 0.050, bone, bevel: 0) }
            s.box(0.085, 0.032, 0.044, 0.320, 0.420, 0, bone, bevel: 0.008); s.box(0.070, 0.012, 0.038, 0.318, 0.402, 0, bone, bevel: 0.003); s.ball(0.008, 0.305, 0.444, 0.020, c.ink, seg: 5) }
        // 地球儀、樹、旗幟
        s.cyl(0.12, 0.07, 0.76, 0.034, 0.62, c.main.shade(-0.06), seg: 16); s.cyl(0.014, 0.08, 0.76, 0.10, 0.62, c.accent, seg: 8); s.ball(0.115, 0.76, 0.275, 0.62, IslePaint(0.36, 0.62, 0.80), seg: 20); for (a, h, r) in [(Float(0.3), Float(0.04), Float(0.056)), (1.5, -0.02, 0.050), (2.7, 0.04, 0.060), (4.1, 0.0, 0.050), (5.2, 0.05, 0.044)] { s.ball(r, 0.76 + cos(a) * 0.070, 0.275 + h, 0.62 + sin(a) * 0.070, c.leaf, seg: 10) }; s.at(0.76, 0.275, 0.62, yaw: 0.5, roll: 0.4) { s.ring(0.135, 0.009, 0, 0, 0, c.accent, seg: 28) }
        for x in [Float(-1.30), 1.30] { s.cypress(c, x, 0.034, 0.10, 1.1); s.cypress(c, x, 0.034, -0.80, 1.2); s.bush(c, x, 0.034, 0.82, 0.075, flower: c.pink); s.lamp(c, x * 0.93, 0.034, 0.42, h: 0.34) }; for x in [Float(-0.24), 0.24] { s.pot(c, x, 0.042, 0.50, 1.8) }; s.bench(c, 0.34, 0.042, 0.74, w: 0.20)
    }

    private static func grandLibrary(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.stone.shade(0.22))
        s.cyl(0.84, 0.040, 0, 0.034, -0.08, c.main.shade(-0.1), seg: 8)
        // 八角圓廳
        let y0: Float = 0.074, z: Float = -0.08
        s.at(0, y0, z, yaw: .pi / 8) { s.cyl(0.70, 0.44, 0, 0, 0, c.main, seg: 8); s.cyl(0.72, 0.030, 0, 0.44, 0, c.main.shade(0.2), seg: 8); s.cyl(0.72, 0.050, 0, 0, 0, c.main.shade(-0.12), seg: 8) }
        let reach: Float = 0.70 * cos(Float.pi / 8)
        for i in 0..<8 { s.at(0, y0, z, yaw: Float(i) * .pi / 4) { s.at(0, 0, reach) {
            for k in [Float(-0.225), 0.225] { s.cyl(0.026, 0.37, k, 0.055, 0.012, c.main.shade(0.25), seg: 10); s.box(0.064, 0.020, 0.064, k, 0.42, 0.012, c.accent, bevel: 0.002) }
            if i == 0 { return }
            // 整面書牆的拱窗
            s.at(0, 0.09, 0) { s.box(0.27, 0.21, 0.014, 0, 0, 0, c.accent, bevel: 0); s.disc(0.135, 0.014, 0, 0.21, -0.007, c.accent, seg: 20); s.box(0.24, 0.20, 0.020, 0, 0.005, 0, c.window, bevel: 0); s.disc(0.12, 0.020, 0, 0.205, -0.010, c.window, seg: 20); for r in 0..<2 { s.box(0.24, 0.008, 0.028, 0, 0.005 + Float(r) * 0.095, 0, c.wood, bevel: 0); for b in 0..<10 where (b + r + i) % 6 != 0 { s.box(0.018, 0.045 + IsleScenery.noise(b, r + i) * 0.028, 0.026, -0.103 + Float(b) * 0.023, 0.012 + Float(r) * 0.095, 0, spines[(b * 5 + r + i) % 6], bevel: 0) } }; for k in [Float(-0.06), 0, 0.06] { s.box(0.006, 0.28, 0.030, k, 0.0, 0, c.main, bevel: 0) } }
        } } }
        // 第二層與穹頂
        let y1 = y0 + 0.47; s.at(0, y1, z, yaw: .pi / 8) { s.cyl(0.52, 0.22, 0, 0, 0, c.main, seg: 16); s.cyl(0.545, 0.025, 0, 0.22, 0, c.main.shade(0.2), seg: 16) }
        for i in 0..<16 { s.at(0, y1, z, yaw: Float(i) / 16 * 2 * .pi) { s.at(0, 0.045, 0.508) { s.window(c, 0, 0, 0.10, 0.13, .arch, frame: c.accent) } } }
        let y2 = y1 + 0.245, r: Float = 0.50; s.ball(r, 0, y2, z, c.second.finished(.gloss), sy: 0.90, from: 0.5, to: 1, seg: 36)
        for i in 0..<16 { let a = Float(i) / 16 * 2 * .pi; for k in 0..<7 { let u = Float(k) / 7 * 1.38, v = Float(k + 1) / 7 * 1.38; s.rod(V3(cos(a) * cos(u) * r, y2 + sin(u) * r * 0.9, z + sin(a) * cos(u) * r), V3(cos(a) * cos(v) * r, y2 + sin(v) * r * 0.9, z + sin(a) * cos(v) * r), 0.008, c.accent, seg: 4) } }
        s.cyl(0.105, 0.11, 0, y2 + 0.43, z, c.main, seg: 12); for i in 0..<8 { s.at(0, y2 + 0.45, z, yaw: Float(i) * .pi / 4) { s.at(0, 0, 0.100) { s.box(0.036, 0.065, 0.010, 0, 0, 0, c.window, bevel: 0) } } }; s.cyl(0.118, 0.016, 0, y2 + 0.54, z, c.accent, seg: 16); s.ball(0.10, 0, y2 + 0.556, z, c.accent, from: 0.5, to: 1, seg: 16); s.cyl(0.008, 0.10, 0, y2 + 0.65, z, c.gold, seg: 6); s.ball(0.020, 0, y2 + 0.76, z, c.gold, seg: 8)
        // 大門廊
        s.steps(0, 0.80, 0.62, 0.05, 2, c.main.shade(-0.06), run: 0.055, y: 0.034); s.box(0.60, 0.040, 0.24, 0, 0.034, 0.68, c.main.shade(-0.06), bevel: 0.003); for k in [Float(-0.24), -0.10, 0.10, 0.24] { s.cone(0.028, 0.023, 0.34, k, 0.074, 0.74, c.main.shade(0.25), seg: 12); s.box(0.068, 0.020, 0.068, k, 0.412, 0.74, c.accent, bevel: 0.002) }; s.box(0.62, 0.060, 0.28, 0, 0.432, 0.66, c.main.shade(0.12), bevel: 0.003); s.at(0, 0.436, 0.802) { s.sign(0, 0, 0.42, 0.050, c.main, c.second, out: 0, strokes: 5) }; s.at(0, 0.492, 0.66) { s.polygon([V3(-0.31, 0, 0.13), V3(0.31, 0, 0.13), V3(0, 0.15, 0.13)], c.main.shade(-0.05)); for k in [Float(-1), 1] { let q = [V3(k * 0.335, 0, 0.15), V3(0, 0.165, 0.15), V3(0, 0.165, -0.13), V3(k * 0.335, 0, -0.13)]; s.polygon(k > 0 ? q : q.reversed(), c.second); s.rod(V3(k * 0.325, 0.006, 0.14), V3(0, 0.163, 0.14), 0.014, c.main.shade(0.2), seg: 5) }; s.at(0, 0.030, 0.132) { s.box(0.10, 0.055, 0.010, 0, 0, 0, c.accent, bevel: 0); s.box(0.006, 0.055, 0.014, 0, 0, 0, c.main, bevel: 0) } }
        s.at(0, y0, 0.572) { s.box(0.19, 0.25, 0.016, 0, 0, 0, c.accent, bevel: 0); s.disc(0.095, 0.016, 0, 0.25, -0.008, c.accent, seg: 18); s.box(0.16, 0.24, 0.022, 0, 0, 0, c.darkWood, bevel: 0); s.disc(0.080, 0.022, 0, 0.24, -0.011, c.darkWood, seg: 18); s.box(0.006, 0.31, 0.026, 0, 0, 0, c.gold, bevel: 0) }
        // 石獅與書堆、樹
        for k in [Float(-1), 1] { s.box(0.13, 0.08, 0.17, k * 0.46, 0.034, 0.80, c.main.shade(-0.08), bevel: 0.006); s.at(k * 0.46, 0.114, 0.80) { let stone = c.main.shade(0.05); s.ball(0.045, 0, 0.045, -0.025, stone, sz: 1.5, seg: 11); s.ball(0.050, 0, 0.100, 0.040, stone.shade(-0.1), seg: 12); s.ball(0.036, 0, 0.100, 0.060, stone, seg: 11); s.ball(0.016, 0, 0.092, 0.094, stone, seg: 7); for e in [Float(-0.025), 0.025] { s.rod(V3(e, 0.050, 0.030), V3(e, 0.008, 0.075), 0.014, stone); s.ball(0.005, e * 0.6, 0.110, 0.092, c.ink, seg: 4) } } }
        stack(s, -0.80, 0.034, 0.72, 6, 0.17, 0.12, 0.034, seed: 1); stack(s, 0.80, 0.034, 0.74, 4, 0.17, 0.12, 0.034, seed: 3); for (x, zz) in [(Float(-0.84), Float(-0.84)), (0.84, -0.84)] { s.cypress(c, x, 0.034, zz, 1.5) }; for x in [Float(-0.84), 0.84] { s.lamp(c, x, 0.034, 0.44, h: 0.32) }
    }
}
