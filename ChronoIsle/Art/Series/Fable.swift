import Foundation

/// 雲上童話：從前從前，有人把手機放進抽屜。
extension IsleSeriesArt {
    static let fable: [IsleSeriesArt] = [
        IsleSeriesArt(.fable, "gingerbread_house", "薑餅屋", .ed1Common, .single, "#C98244", "#FFF7EC", "#E5484D", "可以吃，但先問過主人", gingerbread),
        IsleSeriesArt(.fable, "teacup_house", "茶杯小屋", .ed1Common, .single, "#FFF7EC", "#7DB8E8", "#F9A8D4", "三點的下午茶，永遠不會遲到", teacupHouse),
        IsleSeriesArt(.fable, "wishing_well", "許願井", .ed1Common, .single, "#B8BCC8", "#B4532A", "#FDE68A", "丟一枚硬幣，換一個不急著實現的願望", wishingWell),
        IsleSeriesArt(.fable, "toy_box", "玩具箱", .ed1Common, .single, "#4F8FE0", "#F6BD60", "#E5484D", "晚上沒人的時候，他們會開會", toyBox),
        IsleSeriesArt(.fable, "frog_pond", "青蛙王子的池塘", .ed1Common, .single, "#6DBE6B", "#63B7D6", "#FACC15", "他已經不想變回去了", frogPond),
        IsleSeriesArt(.fable, "pumpkin_carriage", "南瓜馬車", .ed2Craft, .duo, "#F28C28", "#FFF7EC", "#FACC15", "十二點前到家，是個很好的習慣", pumpkinCarriage),
        IsleSeriesArt(.fable, "beanstalk", "通天豌豆藤", .ed2Craft, .single, "#4FA85A", "#F8FAFF", "#FACC15", "一天長一點，不知不覺就碰到了雲", beanstalk),
        IsleSeriesArt(.fable, "boot_house", "靴子裡的家", .ed2Craft, .single, "#9A5B3A", "#F6BD60", "#5FA8D3", "走了很遠的路，最後在鞋子裡住下來", bootHouse),
        IsleSeriesArt(.fable, "braid_tower", "長髮高塔", .ed3Landmark, .single, "#D8CFC4", "#7C5CC4", "#F6C453", "窗戶很高，風景很好，髮辮很長", braidTower),
        IsleSeriesArt(.fable, "sleeping_dragon", "打瞌睡的龍", .ed3Landmark, .square, "#4FB286", "#F6E3A8", "#FACC15", "他守著寶藏，也守著午睡", sleepingDragon),
    ]

    private static func gingerbread(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.pink.shade(0.5))
        let b = s.block(0.56, 0.32, 0.46, 0, 0.035, -0.10, c.main, bevel: 0.016)
        for side in IsleSide.allCases { s.face(b, side) { let w = b.width(side); s.box(w, 0.022, 0.016, 0, 0.0, 0, c.second, bevel: 0.006); for i in 0..<7 { s.ball(0.014, w * (Float(i) / 6 - 0.5) * 0.94, 0.30, 0.004, c.second, seg: 6) } } }
        s.face(b) {
            s.box(0.16, 0.22, 0.016, 0, 0, 0, c.second, bevel: 0); s.disc(0.08, 0.016, 0, 0.22, -0.002, c.second, seg: 16)
            s.box(0.125, 0.20, 0.022, 0, 0, 0, c.main.shade(-0.32), bevel: 0); s.disc(0.0625, 0.022, 0, 0.20, -0.002, c.main.shade(-0.32), seg: 16)
            s.ball(0.012, 0.035, 0.12, 0.026, c.accent, seg: 6)
            for x in [Float(-0.19), 0.19] { s.window(c, x, 0.12, 0.10, 0.10, .cross, frame: c.second) }
        }
        s.windows(b, c, cols: 2, w: 0.10, h: 0.10, base: 0.12, sides: [.right, .left, .back], frame: c.second)
        s.gableRoof(b, 0.28, c.main.shade(-0.18), wall: c.main, over: 0.06)
        // 屋頂糖霜與彩糖
        let run: Float = 0.23 + 0.06
        let candy = [c.accent, IslePaint(0.45, 0.80, 0.56), c.gold.finished(.matte), c.pink, IslePaint(0.45, 0.68, 0.94)]
        for side in [Float(1), -1] { for i in 0..<5 { for k in 0..<3 {
            let t: Float = 0.20 + Float(k) * 0.30, x: Float = -0.26 + Float(i) * 0.13 + (k == 1 ? 0.03 : 0)
            s.ball(0.028, x, b.top + 0.28 - 0.28 / 0.23 * run * t + 0.042, -0.10 + side * run * t, candy[(i + k * 2) % 5].finished(.gloss), sy: 0.7, seg: 8)
        } } }
        for i in 0..<9 { s.ball(0.030, -0.31 + Float(i) * 0.0775, b.top + 0.315, -0.10, c.second, sy: 0.8, seg: 8) }
        for side in [Float(1), -1] { for i in 0..<9 { s.ball(0.024, -0.31 + Float(i) * 0.0775, b.top - 0.050, -0.10 + side * (run - 0.004), c.second, sy: 1.1, seg: 7) } }
        s.cyl(0.040, 0.16, 0.16, b.top + 0.15, -0.20, c.main.shade(-0.1), seg: 10); s.ball(0.052, 0.16, b.top + 0.315, -0.20, c.second, sy: 0.6, seg: 10); s.smoke(0.16, 0.74, -0.20)
        // 枴杖糖與棒棒糖
        for side in [Float(-1), 1] {
            for k in 0..<5 { s.cyl(0.018, 0.045, side * 0.16, 0.035 + Float(k) * 0.045, 0.22, k % 2 == 0 ? c.accent : c.second, seg: 9) }
            for k in 0..<4 { let a0 = Float(k) / 4 * .pi, a1 = Float(k + 1) / 4 * .pi, cx = side * 0.16 - side * 0.035; s.rod(V3(cx + side * cos(a0) * 0.035, 0.26 + sin(a0) * 0.035, 0.22), V3(cx + side * cos(a1) * 0.035, 0.26 + sin(a1) * 0.035, 0.22), 0.017, k % 2 == 0 ? c.second : c.accent, seg: 8) }
            s.cyl(0.008, 0.17, side * 0.35, 0.035, 0.26, c.white, seg: 5); s.at(side * 0.35, 0.25, 0.26, yaw: 0.6) { s.disc(0.070, 0.028, 0, 0, -0.014, side < 0 ? c.pink : candy[4], seg: 18); s.ring(0.044, 0.007, 0, 0, 0.014, c.white, seg: 16) }
        }
        for i in 0..<5 { s.cyl(0.048, 0.008, Float(i % 2) * 0.04 - 0.02, 0.034, 0.20 + Float(i) * 0.055, candy[i].shade(0.3), seg: 10) }
        for (x, z, p) in [(Float(-0.38), Float(-0.20), 1), (0.38, -0.02, 2), (-0.38, 0.06, 0), (0.38, -0.30, 3)] { s.cone(0.052, 0.006, 0.13, x, 0.033, z, candy[p].finished(.gloss), seg: 10) }
    }

    private static func teacupHouse(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        s.lathe([(0.20, 0), (0.24, 0.012), (0.41, 0.045), (0.415, 0.055), (0.24, 0.030), (0, 0.026)], 0, 0.034, 0, c.main.finished(.gloss), seg: 32)
        s.ring(0.385, 0.008, 0, 0.083, 0, c.second, flat: true, seg: 32)
        s.at(-0.03, 0.055, -0.02) {
            s.lathe([(0.13, 0), (0.15, 0.02), (0.23, 0.13), (0.27, 0.27), (0.285, 0.40)], 0, 0, 0, c.main.finished(.gloss), seg: 32)
            s.ring(0.283, 0.012, 0, 0.40, 0, c.second, flat: true, seg: 32)
            s.lathe([(0.2615, 0.235), (0.2735, 0.285)], 0, 0, 0, c.second, seg: 32)
            s.cyl(0.272, 0.010, 0, 0.375, 0, IslePaint(0.66, 0.38, 0.20, finish: .gloss), seg: 28)
            for i in 0..<9 { let a = Float(i) / 9 * 2 * .pi + 0.35; if i == 1 { continue }; s.at(0, 0.135, 0, yaw: a) { s.at(0, 0, 0.238) { for k in 0..<5 { let t = Float(k) * 1.2566; s.ball(0.015, cos(t) * 0.019, sin(t) * 0.019, 0, c.accent, sz: 0.4, seg: 6) }; s.ball(0.011, 0, 0, 0.005, c.gold, sz: 0.5, seg: 6) } } }
            // 把手
            s.at(0.335, 0.235, 0) { s.ring(0.095, 0.024, 0, 0, 0, c.main.finished(.gloss), seg: 20) }
            // 門窗
            s.at(0, 0, 0, yaw: 0) { s.at(0, 0.008, 0.20, pitch: 0.20) { s.box(0.13, 0.17, 0.05, 0, 0, 0, c.second, bevel: 0); s.disc(0.065, 0.05, 0, 0.17, -0.025, c.second, seg: 16); s.box(0.10, 0.155, 0.058, 0, 0.005, 0, c.wood, bevel: 0); s.disc(0.050, 0.058, 0, 0.16, -0.029, c.wood, seg: 14); s.ball(0.009, 0.030, 0.10, 0.034, c.gold, seg: 5) } }
            for yaw in [Float(0.95), -0.95, 2.6, 3.7] { s.at(0, 0.26, 0, yaw: yaw) { s.at(0, 0.035, 0.262) { s.disc(0.052, 0.018, 0, 0, -0.006, c.second, seg: 16); s.disc(0.038, 0.024, 0, 0, -0.006, c.window, seg: 16); s.box(0.007, 0.076, 0.028, 0, -0.038, 0.004, c.main, bevel: 0) } } }
            // 湯匙、茶包、方糖
            s.at(-0.10, 0.37, -0.08, roll: 0.35) { s.cyl(0.011, 0.36, 0, 0, 0, c.steel, seg: 7); s.ball(0.045, 0, 0.385, 0, c.steel, sy: 1.35, sz: 0.4, seg: 12) }
            s.rod(V3(0.10, 0.385, 0.16), V3(0.155, 0.415, 0.235), 0.003, c.white, seg: 4); s.rod(V3(0.155, 0.415, 0.235), V3(0.175, 0.305, 0.262), 0.003, c.white, seg: 4)
            s.at(0.180, 0.255, 0.263, yaw: 0.6) { s.box(0.055, 0.060, 0.008, 0, 0, 0, c.accent, bevel: 0) }
            s.smoke(0.05, 0.50, 0)
        }
        s.box(0.055, 0.045, 0.055, 0.29, 0.085, 0.20, c.white, bevel: 0.006); s.box(0.050, 0.042, 0.050, 0.24, 0.080, 0.27, c.white.shade(-0.03), bevel: 0.006)
        s.bush(c, -0.38, 0.033, -0.38, 0.06, flower: c.accent); s.bush(c, 0.39, 0.033, -0.39, 0.055, flower: c.white); IsleScenery.flowers(s, -0.38, 0.033, 0.38, c.accent)
    }

    private static func wishingWell(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        s.cyl(0.33, 0.012, 0, 0.032, -0.04, c.stone.shade(0.15), seg: 18)
        for row in 0..<4 { for i in 0..<12 { let a = (Float(i) + (row % 2 == 0 ? 0 : 0.5)) / 12 * 2 * .pi; s.at(0, 0.040 + Float(row) * 0.058, -0.04, yaw: a) { s.box(0.108, 0.054, 0.070, 0, 0, 0.185, c.main.shade((IsleScenery.noise(i, row) - 0.5) * 0.22), bevel: 0.010) } } }
        s.cyl(0.165, 0.012, 0, 0.20, -0.04, c.deepWater, seg: 20)
        for (x, z) in [(Float(-0.05), Float(-0.08)), (0.06, 0.0), (0.0, 0.04)] { s.cyl(0.013, 0.004, x, 0.212, z, c.gold, seg: 8) }
        for i in 0..<12 { s.at(0, 0.272, -0.04, yaw: Float(i) / 12 * 2 * .pi) { s.box(0.116, 0.026, 0.095, 0, 0, 0.185, c.main.shade(0.12), bevel: 0.008) } }
        for x in [Float(-0.22), 0.22] { s.box(0.034, 0.52, 0.034, x, 0.28, -0.04, c.wood, bevel: 0.006); s.rod(V3(x, 0.66, -0.04), V3(x * 0.62, 0.78, -0.04), 0.011, c.wood) }
        s.rod(V3(-0.25, 0.58, -0.04), V3(0.28, 0.58, -0.04), 0.018, c.wood.shade(0.15), seg: 9)
        s.rod(V3(-0.05, 0.58, -0.04), V3(0.05, 0.58, -0.04), 0.032, c.cream, seg: 10)
        s.rod(V3(0.28, 0.58, -0.04), V3(0.28, 0.50, -0.04), 0.010, c.iron); s.rod(V3(0.28, 0.50, -0.04), V3(0.34, 0.50, -0.04), 0.010, c.iron)
        s.rod(V3(0.0, 0.56, -0.01), V3(0.0, 0.45, -0.01), 0.005, c.cream, seg: 4)
        s.ring(0.036, 0.004, 0, 0.445, -0.01, c.iron, seg: 12)
        s.cone(0.036, 0.046, 0.075, 0, 0.345, -0.01, c.wood, seg: 11); s.cyl(0.045, 0.010, 0, 0.372, -0.01, c.iron, seg: 11); s.ring(0.046, 0.005, 0, 0.42, -0.01, c.iron, flat: true, seg: 12)
        s.gable(0.56, 0.20, 0.50, 0, 0.78, -0.04, c.second, wall: c.wood)
        for side in [Float(1), -1] { for i in 0..<8 { s.rod(V3(-0.245 + Float(i) * 0.07, 0.985, -0.04 + side * 0.004), V3(-0.245 + Float(i) * 0.07, 0.800, -0.04 + side * 0.245), 0.007, c.second.shade(0.18), seg: 4) } }
        for (i, p) in [(Float(-0.20), Float(0.30), Float(0.19)), (-0.16, 0.20, 0.21), (-0.24, 0.13, 0.17), (0.22, 0.70, 0.0), (0.22, 0.58, 0.0), (0.20, 0.34, 0.14)].enumerated() { s.ball(0.040, p.0, p.1, p.2 - 0.03, c.leaf.shade(Float(i % 3) * 0.08), sy: 0.9, seg: 8); if i % 2 == 0 { s.ball(0.014, p.0 + 0.02, p.1 + 0.02, p.2 + 0.006, c.pink, seg: 5) } }
        for i in 0..<4 { s.cyl(0.045, 0.006, 0.02 - Float(i % 2) * 0.05, 0.034, 0.24 + Float(i) * 0.06, c.stone, seg: 8) }
        IsleScenery.flowers(s, 0.34, 0.034, 0.34, c.accent); IsleScenery.flowers(s, -0.36, 0.034, 0.34, c.pink); s.bush(c, -0.38, 0.034, -0.34, 0.065); s.ball(0.010, 0.10, 0.30, 0.18, c.lit(c.accent, day: 0.5), seg: 5)
    }

    private static func toyBox(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.cream)
        for i in 0..<6 { for k in 0..<6 where (i + k) % 2 == 0 { s.box(0.146, 0.004, 0.146, -0.367 + Float(i) * 0.1468, 0.034, -0.367 + Float(k) * 0.1468, c.pink.shade(0.3), bevel: 0) } }
        let x: Float = -0.06, z: Float = -0.16
        s.box(0.58, 0.28, 0.36, x, 0.036, z, c.main, bevel: 0.012)
        for dx in [Float(-0.27), 0.27] { s.box(0.045, 0.285, 0.372, x + dx, 0.036, z, c.second, bevel: 0.006) }
        s.box(0.52, 0.012, 0.30, x, 0.308, z, c.ink, bevel: 0)
        s.at(x, 0.18, z + 0.18) { s.star(0.075, 0, 0, 0.002, c.second, thick: 0.014) }
        for side in [IsleSide.left, .right] { let b = IsleBlock(w: 0.64, h: 0.28, d: 0.36, x: x, y: 0.036, z: z); s.face(b, side) { s.rod(V3(-0.05, 0.19, 0.016), V3(0.05, 0.19, 0.016), 0.010, c.cream) ; for k in [Float(-0.05), 0.05] { s.rod(V3(k, 0.19, -0.01), V3(k, 0.19, 0.016), 0.008, c.cream) } } }
        // 箱蓋開著
        s.at(x, 0.315, z - 0.18, pitch: -0.42) { s.box(0.60, 0.34, 0.030, 0, 0, -0.01, c.main.shade(0.1), bevel: 0.008); s.box(0.50, 0.25, 0.036, 0, 0.04, -0.01, c.second.shade(0.2), bevel: 0) }
        // 小熊、彈簧小丑、積木塔、球、火車
        s.at(x - 0.16, 0.32, z + 0.02) { let fur = IslePaint(0.78, 0.53, 0.33); s.ball(0.075, 0, 0.02, 0, fur, seg: 12); s.ball(0.065, 0, 0.125, 0.01, fur, seg: 13); for k in [Float(-1), 1] { s.ball(0.025, k * 0.050, 0.178, 0.005, fur, seg: 8); s.ball(0.022, k * 0.072, 0.055, 0.045, fur, seg: 8); s.ball(0.008, k * 0.024, 0.138, 0.070, c.ink, seg: 5) }; s.ball(0.027, 0, 0.112, 0.060, fur.shade(0.4), seg: 8); s.ball(0.009, 0, 0.122, 0.086, c.ink, seg: 5); s.box(0.06, 0.026, 0.02, 0, 0.055, 0.066, c.accent, bevel: 0.004) }
        s.at(x + 0.02, 0.31, z) { for i in 0..<7 { s.ring(0.034, 0.007, 0, 0.012 + Float(i) * 0.026, 0, c.steel, flat: true, seg: 12) }; s.ring(0.048, 0.018, 0, 0.198, 0, c.white, flat: true, seg: 12); s.ball(0.052, 0, 0.250, 0, IslePaint(0.99, 0.88, 0.78), seg: 12); s.ball(0.013, 0, 0.250, 0.052, c.accent, seg: 7); for k in [Float(-1), 1] { s.ball(0.007, k * 0.019, 0.266, 0.046, c.ink, seg: 5); s.at(0, 0.285, 0, roll: -k * 0.75) { s.cone(0.036, 0.004, 0.13, 0, 0, 0, k < 0 ? c.accent : c.main, seg: 9); s.ball(0.013, 0, 0.135, 0, c.gold, seg: 6) } } }
        s.at(x + 0.18, 0.31, z + 0.02, roll: 0.12) { s.box(0.07, 0.16, 0.05, 0, 0, 0, c.accent, bevel: 0.008); s.box(0.02, 0.10, 0.02, 0, 0.16, 0, c.second, bevel: 0.004); s.ball(0.04, 0, 0.27, 0, c.second, sy: 0.5, seg: 9) }
        let blocks: [(Float, Float, Float, IslePaint)] = [(0.30, 0.035, 0.02, c.accent), (0.30, 0.135, 0.02, c.second), (0.19, 0.035, 0.07, IslePaint(0.45, 0.80, 0.56))]
        for b in blocks { s.box(0.10, 0.10, 0.10, b.0, b.1, b.2, b.3, bevel: 0.010); s.at(b.0, b.1 + 0.018, b.2 + 0.050) { s.sign(0, 0, 0.066, 0.066, b.3.shade(0.4), b.3.shade(-0.2), out: -0.006, strokes: 1) } }
        s.ball(0.075, -0.30, 0.108, 0.20, c.accent, seg: 16); s.lathe([(0.0755, 0), (0.0755, 0.03)], -0.30, 0.093, 0.20, c.white, seg: 16)
        s.at(0.10, 0.035, 0.30) {
            for (i, dx) in [Float(0.14), 0, -0.13].enumerated() { let p = [c.accent, c.main, c.second][i]; for (ddx, side) in [(Float(-0.03), Float(-1)), (0.03, -1), (-0.03, 1), (0.03, 1)] { s.disc(0.018, 0.012, dx + ddx, 0.018, side * 0.036 - 0.006, c.ink, seg: 9) }; s.box(0.11, 0.045, 0.066, dx, 0.022, 0, p, bevel: 0.006); if i == 0 { s.rod(V3(dx, 0.085, 0), V3(dx + 0.05, 0.085, 0), 0.022, p); s.box(0.045, 0.07, 0.066, dx - 0.030, 0.06, 0, p, bevel: 0.005); s.cyl(0.010, 0.05, dx + 0.032, 0.10, 0, c.ink, seg: 7) } else { for k in 0..<3 { s.ball(0.020, dx - 0.03 + Float(k) * 0.03, 0.075, 0, [c.gold, c.pink, c.leaf][(k + i) % 3], seg: 7) } } }
            s.rod(V3(-0.10, 0.03, 0), V3(0.10, 0.03, 0), 0.005, c.iron, seg: 4)
        }
    }

    private static func frogPond(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(3)
        s.pad(.single, c.grass)
        s.plate([(-0.38, -0.05), (-0.30, -0.30), (-0.05, -0.38), (0.24, -0.34), (0.38, -0.10), (0.36, 0.18), (0.16, 0.34), (-0.14, 0.34), (-0.34, 0.20)], 0.030, 0.008, c.second)
        for (i, p) in [(Float(-0.40), Float(-0.12)), (-0.32, -0.32), (-0.14, -0.40), (0.10, -0.40), (0.30, -0.34), (0.41, -0.10), (0.40, 0.16), (0.26, 0.32), (0.0, 0.40), (-0.22, 0.34), (-0.38, 0.18)].enumerated() { s.ball(0.055 + Float(i % 3) * 0.008, p.0, 0.040, p.1, c.stone.shade(Float(i % 3) * 0.08 - 0.06), sy: 0.6, seg: 8) }
        func pad(_ x: Float, _ z: Float, _ r: Float, _ turn: Float) { s.at(x, 0.038, z, yaw: turn) { for i in 0..<14 { let a = 0.30 + Float(i) / 14 * 5.7, b = 0.30 + Float(i + 1) / 14 * 5.7; s.polygon([V3(0, 0.014, 0), V3(cos(b) * r, 0.014, sin(b) * r), V3(cos(a) * r, 0.014, sin(a) * r)], c.main.shade(Float(i % 2) * 0.06 - 0.16)); s.polygon([V3(cos(a) * r, 0, sin(a) * r), V3(cos(a) * r, 0.014, sin(a) * r), V3(cos(b) * r, 0.014, sin(b) * r), V3(cos(b) * r, 0, sin(b) * r)], c.main.shade(-0.3)) } } }
        pad(-0.02, -0.02, 0.19, 0.4); pad(0.24, 0.14, 0.10, 2.0); pad(-0.24, 0.10, 0.085, 4.0); pad(0.20, -0.22, 0.09, 1.1)
        s.moving(.bob(height: 0.008), -0.02, 0.052, -0.02) {
            s.ball(0.105, 0, 0.075, 0, c.main, sx: 1.12, sy: 0.85, seg: 16); s.ball(0.085, 0, 0.066, 0.034, c.cream, sy: 0.85, seg: 14)
            s.ball(0.088, 0, 0.170, 0.012, c.main, sx: 1.18, sy: 0.80, seg: 16)
            for k in [Float(-1), 1] { s.ball(0.033, k * 0.055, 0.232, 0.018, c.main, seg: 10); s.ball(0.024, k * 0.056, 0.236, 0.032, c.white, seg: 9); s.ball(0.012, k * 0.055, 0.238, 0.050, c.ink, seg: 7); s.ball(0.045, k * 0.100, 0.035, 0.005, c.main.shade(-0.08), sy: 0.8, sz: 1.3, seg: 10); s.ball(0.022, k * 0.085, 0.010, 0.085, c.main.shade(-0.1), sy: 0.4, seg: 7); s.ball(0.014, k * 0.070, 0.160, 0.082, c.pink, sz: 0.4, seg: 6) }
            for i in 0..<5 { let a = Float.pi * (1.22 + 0.14 * Float(i)); s.ball(0.005, cos(a) * 0.045, 0.178 + sin(a) * 0.030, 0.098, c.ink, seg: 4) }
            s.cyl(0.044, 0.026, 0, 0.240, -0.004, c.accent.finished(.metal), seg: 14); for i in 0..<5 { let a = Float(i) * 1.2566; s.cone(0.015, 0.002, 0.034, cos(a) * 0.036, 0.264, -0.004 + sin(a) * 0.036, c.accent.finished(.metal), seg: 5); s.ball(0.007, cos(a) * 0.036, 0.300, -0.004 + sin(a) * 0.036, c.vermilion, seg: 5) }
        }
        for (x, z) in [(Float(0.24), Float(0.14)), (0.20, -0.22)] { for i in 0..<7 { let a = Float(i) / 7 * 2 * .pi; s.at(x, 0.060, z, yaw: a, roll: -0.7) { s.ball(0.034, 0, 0.026, 0, c.pink.shade(Float(i % 2) * 0.2), sx: 0.45, sz: 0.6, seg: 7) } }; s.ball(0.015, x, 0.078, z, c.gold, seg: 6) }
        for (x, z, h) in [(Float(-0.30), Float(-0.20), Float(0.34)), (-0.26, -0.25, 0.28), (-0.34, -0.16, 0.24), (0.34, -0.20, 0.26)] { s.rod(V3(x, 0.036, z), V3(x + 0.01, h, z), 0.006, c.leaf, seg: 4); s.cyl(0.016, 0.075, x + 0.01, h - 0.02, z, c.darkWood, seg: 7) }
        s.ball(0.030, 0.13, 0.060, 0.20, c.gold, seg: 10)
    }

    private static func pumpkinCarriage(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass)
        for z in [Float(-0.12), 0.18] { s.box(1.86, 0.004, 0.05, 0, 0.034, z, c.grass.shade(-0.14), bevel: 0) }
        let x: Float = -0.36, z: Float = 0.03, gold = c.accent.finished(.metal)
        // 南瓜車廂：八瓣
        for i in 0..<10 { let a = Float(i) / 10 * 2 * .pi; s.ball(0.150, x + cos(a) * 0.125, 0.40, z + sin(a) * 0.125, c.main.shade(i % 2 == 0 ? 0.04 : -0.05), sy: 1.30, seg: 14) }
        s.cone(0.05, 0.030, 0.08, x, 0.575, z, c.leaf, seg: 8); s.rod(V3(x, 0.64, z), V3(x + 0.05, 0.71, z + 0.01), 0.020, c.leaf)
        for i in 0..<4 { let a = Float(i) * 1.57 + 0.4; for k in 0..<4 { let t = Float(k) * 0.9, r: Float = 0.08 + Float(k) * 0.03; s.ball(0.012, x + cos(a + t * 0.25) * r, 0.605 - Float(k * k) * 0.006, z + sin(a + t * 0.25) * r, c.leaf, seg: 5) } }
        for side in [Float(1), -1] { s.at(x, 0.30, z, yaw: side > 0 ? 0 : .pi) { s.at(0, 0, 0.262) { s.box(0.15, 0.17, 0.030, 0, 0, 0, gold, bevel: 0); s.disc(0.075, 0.030, 0, 0.17, -0.015, gold, seg: 16); s.box(0.118, 0.07, 0.038, 0, 0.012, 0, c.second, bevel: 0); s.box(0.118, 0.085, 0.038, 0, 0.090, 0, c.window, bevel: 0); s.disc(0.059, 0.038, 0, 0.170, -0.019, c.window, seg: 16) } } }
        // 金色車架與輪
        s.rod(V3(x - 0.32, 0.26, z), V3(x + 0.32, 0.26, z), 0.020, gold)
        for (dx, r) in [(Float(-0.27), Float(0.145)), (0.27, 0.115)] { s.rod(V3(x + dx, r + 0.035, z - 0.24), V3(x + dx, r + 0.035, z + 0.24), 0.012, gold); s.rod(V3(x + dx, r + 0.035, z), V3(x + dx * 0.9, 0.27, z), 0.014, gold)
            for side in [Float(-1), 1] { s.at(x + dx, r + 0.035, z + side * 0.24) { s.ring(r, 0.013, 0, 0, 0, gold, seg: 22); for i in 0..<5 { s.at(0, 0, 0, roll: Float(i) * .pi / 5) { s.box(0.009, r * 1.94, 0.009, 0, -r * 0.97, 0, gold, bevel: 0) } }; s.ball(0.024, 0, 0, 0, c.second, seg: 8) } } }
        s.rod(V3(x - 0.30, 0.26, z), V3(x - 0.40, 0.34, z), 0.014, gold); s.ball(0.026, x - 0.40, 0.36, z, gold, seg: 8)
        s.box(0.13, 0.025, 0.22, x + 0.33, 0.30, z, c.second, bevel: 0.006); s.box(0.02, 0.10, 0.22, x + 0.275, 0.31, z, c.second, bevel: 0.006)
        for side in [Float(-1), 1] { s.cyl(0.006, 0.08, x + 0.25, 0.39, z + side * 0.13, gold, seg: 5); s.ball(0.020, x + 0.25, 0.485, z + side * 0.13, c.bulb, seg: 7); s.rod(V3(x + 0.25, 0.39, z + side * 0.13), V3(x + 0.22, 0.27, z), 0.007, gold) }
        // 兩匹白馬
        for side in [Float(-1), 1] {
            s.at(0.42, 0.035, z + side * 0.115) {
                let coat = c.white
                s.ball(0.085, 0, 0.225, 0, coat, sx: 1.55, seg: 14)
                s.rod(V3(0.09, 0.25, 0), V3(0.165, 0.385, 0), 0.042, coat, seg: 10); s.ball(0.045, 0.165, 0.395, 0, coat, seg: 10); s.rod(V3(0.165, 0.400, 0), V3(0.235, 0.355, 0), 0.028, coat, seg: 9); s.ball(0.029, 0.238, 0.353, 0, coat.shade(-0.08), seg: 8)
                for k in [Float(-0.016), 0.016] { s.cone(0.010, 0.001, 0.035, 0.155, 0.43, k, coat, seg: 5); s.ball(0.006, 0.198, 0.396, k * 1.9, c.ink, seg: 5) }
                for i in 0..<6 { let t = Float(i) / 5; s.ball(0.021, 0.138 - t * 0.085, 0.430 - t * 0.135, 0, gold, sz: 0.6, seg: 6) }
                for (i, p) in [(Float(-0.09), Float(-0.035)), (-0.09, 0.035), (0.09, -0.035), (0.09, 0.035)].enumerated() { let lift: Float = (i + (side > 0 ? 1 : 0)) % 3 == 0 ? 0.05 : 0; s.rod(V3(p.0, 0.19, p.1), V3(p.0 + lift, 0.10 + lift * 0.3, p.1), 0.019, coat); s.rod(V3(p.0 + lift, 0.10 + lift * 0.3, p.1), V3(p.0 + lift * 0.4, 0.014 + lift, p.1), 0.014, coat); s.cyl(0.017, 0.018, p.0 + lift * 0.4, lift, p.1, c.ink, seg: 7) }
                s.rod(V3(-0.125, 0.25, 0), V3(-0.175, 0.13, 0), 0.020, gold)
                s.box(0.10, 0.012, 0.16, 0, 0.302, 0, c.main, bevel: 0.004); s.cone(0.014, 0.004, 0.06, 0.16, 0.435, 0, c.main, seg: 6)
                s.rod(V3(-0.02, 0.24, -side * 0.085), V3(-0.43, 0.28, -side * 0.08), 0.007, gold, seg: 5)
            }
        }
        for (px, pz) in [(Float(-0.84), Float(0.34)), (0.84, 0.34), (-0.82, -0.34), (0.10, -0.38)] { for i in 0..<6 { let a = Float(i) / 6 * 2 * .pi; s.ball(0.032, px + cos(a) * 0.026, 0.060, pz + sin(a) * 0.026, c.main.shade(Float(i % 2) * 0.08), sy: 0.9, seg: 7) }; s.cyl(0.007, 0.03, px, 0.082, pz, c.leaf, seg: 5) }
        s.lamp(c, 0.84, 0.034, -0.34, h: 0.40); s.bush(c, -0.50, 0.034, -0.38, 0.06, flower: c.pink)
    }

    private static func beanstalk(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        for i in 0..<7 { let a = Float(i) * 0.9; s.ball(0.06, cos(a) * 0.09, 0.040, sin(a) * 0.09 - 0.04, c.soil, sy: 0.5, seg: 8) }
        // 三股藤蔓盤旋
        let n = 34
        for strand in 0..<3 {
            func p(_ i: Int) -> V3 { let t = Float(i) / Float(n), a = Float(strand) * 2.094 + t * 9.5, r: Float = 0.085 - 0.045 * t; return V3(cos(a) * r, 0.035 + t * 1.32, -0.04 + sin(a) * r) }
            for i in 0..<n { let t = Float(i) / Float(n); s.rod(p(i), p(i + 1), 0.040 - 0.018 * t, c.main.shade(Float(strand) * 0.08 - 0.10), seg: 8) }
        }
        for i in 0..<15 {
            let t: Float = 0.06 + Float(i) * 0.058, a = Float(i) * 2.2, k: Float = 1.05 - t * 0.45
            s.at(0, 0.035 + t * 1.32, -0.04, yaw: a, roll: 0.35) { s.rod(V3(0.05, 0, 0), V3(0.13 * k, 0.01, 0), 0.009, c.main); s.ball(0.085 * k, 0.19 * k, 0.012, 0, c.main.shade(Float(i % 3) * 0.10 - 0.02), sy: 0.16, sz: 0.66, seg: 10); s.rod(V3(0.11 * k, 0.026, 0), V3(0.265 * k, 0.020, 0), 0.004, c.main.shade(0.35), seg: 4) }
            if i % 4 == 2 { s.at(0, 0.035 + t * 1.32, -0.04, yaw: a + 1.5) { s.rod(V3(0.05, 0, 0), V3(0.12, -0.02, 0), 0.006, c.main); for k in 0..<3 { s.ball(0.020, 0.12 + Float(k) * 0.004, -0.030 - Float(k) * 0.032, 0, c.main.shade(0.25), seg: 7) } } }
        }
        // 雲上小城堡
        for (x, y, z, r) in [(Float(0), Float(1.36), Float(-0.04), Float(0.15)), (-0.15, 1.34, 0.0, 0.11), (0.16, 1.35, -0.02, 0.12), (0.05, 1.33, 0.10, 0.10), (-0.06, 1.34, -0.17, 0.10)] { s.ball(r, x, y, z, c.second, sy: 0.55, seg: 13) }
        s.box(0.15, 0.13, 0.11, 0.0, 1.40, -0.04, c.cream, bevel: 0.006); s.at(0, 1.42, 0.016) { s.box(0.040, 0.075, 0.010, 0, 0, 0, c.wood, bevel: 0) }
        for x in [Float(-0.085), 0.085] { s.cyl(0.032, 0.18, x, 1.39, -0.04, c.cream, seg: 11); s.cone(0.044, 0.002, 0.10, x, 1.57, -0.04, c.accent, seg: 11); s.at(x, 1.49, -0.006) { s.box(0.014, 0.026, 0.006, 0, 0, 0, c.window, bevel: 0) } }
        for i in 0..<4 { s.box(0.020, 0.018, 0.11, -0.055 + Float(i) * 0.037, 1.53, -0.04, c.cream, bevel: 0) }
        // 傑克、母牛木屋
        s.at(0.24, 0.034, 0.28, yaw: 0.4) { s.cone(0.034, 0.024, 0.085, 0, 0, 0, IslePaint(0.36, 0.56, 0.84), seg: 9); s.ball(0.027, 0, 0.110, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.029, 0, 0.119, -0.005, IslePaint(0.72, 0.42, 0.20), seg: 9); s.rod(V3(0.025, 0.07, 0), V3(-0.01, 0.145, 0.045), 0.009, IslePaint(0.36, 0.56, 0.84)) }
        let hut = s.block(0.22, 0.14, 0.18, -0.30, 0.034, 0.26, c.cream); s.face(hut) { s.door(c, 0, 0.06, 0.10, c.wood, step: false) }; s.windows(hut, c, cols: 1, w: 0.06, h: 0.05, base: 0.05, sides: [.right, .left, .back]); s.gableRoof(hut, 0.10, IslePaint(0.86, 0.66, 0.34), wall: c.cream, over: 0.04, ribs: 5)
        s.fence(V3(0.42, 0.034, -0.42), V3(0.42, 0.034, 0.16), 5, c.cream, h: 0.09); IsleScenery.flowers(s, 0.32, 0.034, -0.30, c.pink); IsleScenery.flowers(s, -0.34, 0.034, -0.30, c.accent)
    }

    private static func bootHouse(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let hide = c.main
        // 靴底與鞋身（鞋尖朝右前）
        s.at(0, 0.034, -0.04) {
            func sole(_ k: Float) -> [(x: Float, z: Float)] { [(-0.30, -0.13), (-0.10, -0.15), (0.16, -0.17), (0.34, -0.10), (0.38, 0), (0.34, 0.10), (0.16, 0.17), (-0.10, 0.15), (-0.30, 0.13), (-0.33, 0)].map { ($0.0 * k, $0.1 * k) } }
            s.plate(sole(1.04), 0, 0.045, c.ink); s.box(0.16, 0.03, 0.27, -0.23, 0.045, 0, c.ink, bevel: 0.006)
            s.ball(0.185, 0.18, 0.055, 0, hide, sx: 1.05, sy: 1.0, sz: 0.90, from: 0.5, to: 1, seg: 20)
            s.box(0.42, 0.16, 0.30, -0.08, 0.050, 0, hide, bevel: 0.05)
            s.at(-0.13, 0.10, 0) { s.lathe([(0.190, 0), (0.172, 0.14), (0.175, 0.34), (0.195, 0.52)], 0, 0, 0, hide, seg: 24); s.lathe([(0.200, 0.47), (0.212, 0.50), (0.212, 0.56), (0.196, 0.58)], 0, 0, 0, c.second, seg: 24); s.cyl(0.19, 0.02, 0, 0.53, 0, c.darkWood, seg: 20) }
            s.box(0.03, 0.14, 0.055, -0.315, 0.20, 0, hide.shade(-0.2), bevel: 0.006)
            // 鞋帶
            for i in 0..<5 { let y: Float = 0.225 + Float(i) * 0.082; for k in [Float(-1), 1] { s.at(-0.13, y, 0, yaw: .pi / 2) { s.rod(V3(-0.050 * k, 0, 0.176), V3(0.050 * k, 0.052, 0.178), 0.009, c.second, seg: 5) } } }
            // 門、窗
            s.at(-0.12, 0, 0.150) { s.box(0.13, 0.16, 0.030, 0, 0.045, 0, c.second, bevel: 0); s.disc(0.065, 0.030, 0, 0.205, -0.015, c.second, seg: 14); s.box(0.10, 0.15, 0.040, 0, 0.045, 0, c.accent, bevel: 0); s.disc(0.050, 0.040, 0, 0.195, -0.020, c.accent, seg: 14); s.ball(0.008, 0.030, 0.12, 0.022, c.gold, seg: 5) }
            for (yaw, y) in [(Float(0.25), Float(0.42)), (-0.75, 0.34), (2.9, 0.40), (3.7, 0.28), (0.95, 0.54)] { s.at(-0.13, y, 0, yaw: yaw) { s.at(0, 0, 0.170) { s.disc(0.045, 0.022, 0, 0, -0.004, c.second, seg: 14); s.disc(0.033, 0.028, 0, 0, -0.004, c.window, seg: 14); s.box(0.006, 0.066, 0.031, 0, -0.033, 0, c.second, bevel: 0) } } }
            s.at(0.19, 0.140, 0.125, pitch: -0.45) { s.disc(0.040, 0.030, 0, 0, -0.008, c.second, seg: 14); s.disc(0.029, 0.036, 0, 0, -0.008, c.window, seg: 14) }
            // 屋頂
            s.cone(0.245, 0.010, 0.30, -0.13, 0.67, 0, c.accent, seg: 18); s.ring(0.240, 0.014, -0.13, 0.676, 0, c.accent.shade(0.2), flat: true, seg: 22)
            s.cyl(0.026, 0.14, 0.0, 0.76, 0.02, c.brick, seg: 8); s.cyl(0.034, 0.016, 0.0, 0.895, 0.02, c.brick.shade(-0.2), seg: 8); s.smoke(0.0, 0.95, 0.02); s.ball(0.022, -0.13, 0.975, 0, c.gold, seg: 7)
        }
        for i in 0..<4 { s.cyl(0.042, 0.007, -0.10 + Float(i % 2) * 0.04, 0.034, 0.18 + Float(i) * 0.065, c.stone, seg: 8) }
        s.fence(V3(0.06, 0.034, 0.41), V3(0.42, 0.034, 0.41), 5, c.white, h: 0.08); IsleScenery.flowers(s, 0.24, 0.034, 0.32, c.pink); s.pot(c, -0.26, 0.034, 0.18, 1.3, c.second); s.tree(c, 0.34, 0.034, -0.34, 0.75); s.bush(c, -0.38, 0.034, 0.34, 0.06, flower: c.white)
    }

    private static func braidTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let x: Float = -0.04, z: Float = -0.08
        s.cone(0.27, 0.235, 0.09, x, 0.032, z, c.stone.shade(-0.1), seg: 14)
        for row in 0..<12 { let r: Float = 0.198 - Float(row) * 0.0035, y: Float = 0.11 + Float(row) * 0.070; s.cone(r, r - 0.0035, 0.071, x, y, z, c.main.shade(row % 2 == 0 ? 0.02 : -0.05), seg: 18) ; for i in 0..<4 { let a = Float(i) * 1.57 + Float(row) * 0.9; s.at(x, y + 0.016, z, yaw: a) { s.box(0.060, 0.034, 0.012, 0, 0, r - 0.006, c.main.shade(-0.14), bevel: 0.004) } } }
        s.cone(0.160, 0.255, 0.09, x, 0.945, z, c.darkWood, seg: 16); s.cyl(0.255, 0.27, x, 1.03, z, c.cream, seg: 16)
        for i in 0..<8 { s.at(x, 1.03, z, yaw: Float(i) * .pi / 4 + .pi / 8) { s.box(0.022, 0.27, 0.020, 0, 0, 0.254, c.wood, bevel: 0) }; if i != 0 { s.at(x, 1.03, z, yaw: Float(i) * .pi / 4) { s.at(0, 0, 0.250) { s.window(c, 0, 0.09, 0.090, 0.12, .arch, frame: c.second) } } } }
        s.ring(0.258, 0.014, x, 1.035, z, c.wood, flat: true, seg: 24)
        s.lathe([(0.335, 0), (0.325, 0.018), (0.20, 0.17), (0.085, 0.36), (0.014, 0.53)], x, 1.29, z, c.second, seg: 22); for k in 0..<3 { s.ring([Float(0.262), 0.172, 0.100][k], 0.007, x, 1.29 + [Float(0.095), 0.215, 0.335][k], z, c.second.shade(0.25), flat: true, seg: 22) }
        s.flag(x, 1.80, z, c.gold, c.accent, h: 0.12)
        // 大窗與髮辮
        s.at(x, 1.03, z) { s.at(0, 0, 0.250) { s.archway(0.13, 0.13, 0.022, 0.03, c.wood, seg: 9); s.box(0.13, 0.13, 0.008, 0, 0, 0, c.ink, bevel: 0); s.disc(0.065, 0.008, 0, 0.13, -0.004, c.ink, seg: 14); s.box(0.18, 0.018, 0.05, 0, -0.014, 0.01, c.wood, bevel: 0.003); s.ball(0.040, 0, 0.115, 0.012, IslePaint(0.99, 0.86, 0.74), seg: 11); s.ball(0.044, 0, 0.130, 0.000, c.accent, seg: 11); s.cone(0.050, 0.030, 0.085, 0, 0.0, 0.006, IslePaint(0.76, 0.56, 0.90), seg: 10); for k in [Float(-1), 1] { s.ball(0.005, k * 0.013, 0.113, 0.051, c.ink, seg: 4) } } }
        for i in 0..<20 { let t = Float(i) / 19, y: Float = 1.06 - t * 0.98, side: Float = i % 2 == 0 ? 0.012 : -0.012; s.ball(0.034 - t * 0.008, x + 0.035 + side + sin(t * 5) * 0.018, y, z + 0.288 - min(0.075, t * 0.5) + (t > 0.9 ? 0.03 : 0), c.accent.shade(i % 2 == 0 ? 0.08 : -0.06), sy: 0.95, seg: 8) }
        s.ball(0.030, x + 0.03, 0.055, z + 0.26, c.pink, sy: 0.5, seg: 8)
        for (i, p) in [(Float(2.4), Float(0.16)), (2.6, 0.27), (2.3, 0.38), (2.55, 0.50), (-1.1, 0.18), (-1.25, 0.30), (-1.0, 0.42)].enumerated() { s.at(x, p.1, z, yaw: p.0) { s.ball(0.055, 0, 0, 0.186, c.leaf.shade(Float(i % 3) * 0.08 - 0.05), sz: 0.6, seg: 8); if i % 2 == 0 { s.ball(0.016, 0.02, 0.02, 0.222, c.pink, seg: 5) } } }
        s.tree(c, 0.34, 0.034, -0.32, 0.9); s.bush(c, 0.34, 0.034, 0.20, 0.075, flower: c.pink); s.bush(c, -0.37, 0.034, 0.30, 0.07, flower: c.white); IsleScenery.flowers(s, 0.20, 0.034, 0.36, c.accent)
    }

    private static func sleepingDragon(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(5)
        s.pad(.square, c.grass)
        s.cyl(0.86, 0.008, 0, 0.032, 0, c.grass.shade(-0.1), seg: 28)
        let green = c.main, belly = c.second
        // 金幣山
        s.ball(0.42, 0.02, 0.02, -0.02, c.accent, sy: 0.55, from: 0.5, to: 1, seg: 20)
        for i in 0..<70 { let a = Float(i) * 2.399, r = 0.43 * (Float(i) / 70).squareRoot(), y = 0.02 + 0.55 * max(0, 0.42 * 0.42 - r * r).squareRoot(); s.at(0.02 + cos(a) * r, y, -0.02 + sin(a) * r, yaw: a, pitch: 0.4) { s.cyl(0.026, 0.008, 0, 0, 0, c.gold.shade(Float(i % 3) * 0.1 - 0.08), seg: 8) } }
        for (x, y, z, p) in [(Float(0.12), Float(0.24), Float(0.12), c.vermilion), (-0.14, 0.23, 0.10, IslePaint(0.34, 0.60, 0.94)), (0.02, 0.25, -0.16, IslePaint(0.60, 0.44, 0.90))] { s.ball(0.032, x, y, z, p.finished(.gloss), sy: 1.1, seg: 6) }
        // 盤成一圈的身體：從尾尖繞到脖子
        let n = 40
        func path(_ i: Int) -> (V3, Float) { let t = Float(i) / Float(n), a = -4.15 + t * 5.3, body = sin(min(1, t * 1.25) * .pi * 0.72), r: Float = 0.63 - 0.06 * t, thick: Float = 0.030 + 0.175 * body * (t > 0.78 ? 1 - (t - 0.78) * 1.9 : 1); return (V3(cos(a) * r, 0.035 + thick * 0.80, sin(a) * r), thick) }
        for i in 0...n {
            let (p, r) = path(i)
            s.ball(r, p.x, p.y, p.z, green.shade(i % 2 == 0 ? 0.02 : -0.03), seg: 14)
            if i % 2 == 0 && i > 1 && i < n - 1 { let q = path(i + 1).0, yaw = atan2(-(q.z - p.z), q.x - p.x); s.at(p.x, p.y + r * 0.92, p.z, yaw: yaw) { s.prism([(-0.012, 0), (0.012, 0), (0, 0.05 + r * 0.35)], from: -0.035 - r * 0.12, to: 0.02, c.accent.finished(.matte)) } }
        }
        let tail = path(0).0; s.at(tail.x, tail.y, tail.z, yaw: 0.4) { s.prism([(-0.07, 0), (0, -0.01), (0.07, 0), (0, 0.10)], from: -0.02, to: 0.02, c.accent.finished(.matte)) }
        // 頭：趴在前方
        let neck = path(n).0
        s.at(neck.x + 0.05, 0.13, neck.z + 0.02, yaw: 0.0) {
            let hx: Float = 0.30, hz: Float = 0.72 - (neck.z + 0.02)
            s.rod(V3(0, 0.0, 0), V3(hx * 0.5, 0.0, hz * 0.75), 0.095, green, seg: 12); s.ball(0.10, hx * 0.5, 0, hz * 0.75, green, seg: 12)
            s.at(hx, 0.005, hz) {
                s.ball(0.135, 0, 0.02, 0, green, sx: 1.12, sy: 0.84, seg: 16); s.ball(0.100, 0.150, -0.012, 0.02, green.shade(0.06), sx: 1.15, sy: 0.70, seg: 14); s.ball(0.092, 0.140, -0.045, 0.02, belly, sx: 1.15, sy: 0.55, seg: 12)
                for k in [Float(-1), 1] { s.ball(0.014, 0.245, 0.030, 0.02 + k * 0.035, green.shade(-0.3), seg: 6); s.ball(0.040, 0.050, 0.092, k * 0.078, green.shade(0.1), sy: 0.8, seg: 9); for j in 0..<4 { let a = Float.pi * (1.15 + 0.23 * Float(j)); s.ball(0.006, 0.062 + cos(a) * 0.028, 0.100 + sin(a) * 0.012, k * 0.112, c.ink, seg: 4) }; s.at(-0.06, 0.10, k * 0.07, pitch: k * 0.3, roll: 0.9) { s.cone(0.024, 0.004, 0.14, 0, 0, 0, c.cream, seg: 8) }; s.at(-0.03, 0.05, k * 0.12, pitch: k * 1.0) { s.cone(0.036, 0.004, 0.09, 0, 0, 0, green.shade(-0.1), seg: 6) } }
            }
        }
        // 前爪、收起的翅膀
        for (x, z) in [(Float(0.10), Float(0.74)), (0.26, 0.82)] { s.ball(0.065, x, 0.065, z, green, sx: 1.3, sy: 0.7, seg: 10); for k in 0..<3 { s.cone(0.014, 0.002, 0.035, x + 0.085, 0.035, z - 0.03 + Float(k) * 0.03, c.cream, seg: 5) } }
        for side in [Float(-1), 1] {
            s.at(side * 0.10, 0.36, -0.52) {
                let root = V3(0, -0.02, 0.06), tip = V3(side * 0.26, 0.40, -0.04)
                let fan = [V3(side * 0.10, 0.00, 0.16), V3(side * 0.34, 0.03, 0.14), V3(side * 0.46, 0.12, 0.04), V3(side * 0.50, 0.26, -0.10)]
                let skin = c.accent.finished(.matte)
                for i in 0..<3 { let web = [tip, fan[i + 1], fan[i]]; s.polygon(web, skin.shade(Float(i) * 0.06 - 0.06)); s.polygon(web.reversed(), skin.shade(Float(i) * 0.06 - 0.12)) }
                s.rod(root, tip, 0.024, green)
                for f in fan { s.rod(tip, f, 0.013, green.shade(-0.1)) }
                s.ball(0.026, tip.x, tip.y, tip.z, c.cream, seg: 7)
            }
        }
        s.moving(.bob(height: 0.02), 0.66, 0.34, 0.66) {
            for p in [(Float(0.0), Float(0.0), Float(0.060)), (0.06, 0.13, 0.080), (0.10, 0.30, 0.100)] {
                s.at(p.0, p.1, 0, yaw: 0.4) { let k = p.2, w = c.white.glowing(0.3); s.box(k, k * 0.2, 0.014, 0, k * 0.8, 0, w, bevel: 0); s.box(k, k * 0.2, 0.014, 0, 0, 0, w, bevel: 0); s.rod(V3(-k * 0.38, k * 0.1, 0), V3(k * 0.38, k * 0.9, 0), k * 0.10, w, seg: 5) }
            }
        }
        // 寶箱、盾牌、樹
        s.at(0.18, 0.18, 0.0, yaw: 0.5) { s.box(0.19, 0.11, 0.13, 0, 0, 0, c.wood, bevel: 0.006); s.at(0, 0.11, 0, yaw: 0) { s.prism([(-0.065, 0), (0.065, 0), (0.055, 0.045), (0, 0.065), (-0.055, 0.045)], from: -0.095, to: 0.095, c.wood.shade(0.12)) }; for x in [Float(-0.07), 0.07] { s.box(0.018, 0.114, 0.134, x, 0, 0, c.gold, bevel: 0) }; s.box(0.03, 0.04, 0.140, 0, 0.085, 0, c.gold, bevel: 0) }
        s.tree(c, -0.78, 0.034, -0.78, 1.15); s.tree(c, 0.78, 0.034, -0.76, 1.15); s.bush(c, -0.82, 0.034, 0.82, 0.075, flower: c.pink); s.bush(c, 0.86, 0.034, 0.30, 0.06, flower: c.white)
    }
}
