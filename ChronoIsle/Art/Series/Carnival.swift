import Foundation

/// 不散的遊園會：燈串、爆米花與再玩一次。
extension IsleSeriesArt {
    static let carnival: [IsleSeriesArt] = [
        IsleSeriesArt(.carnival, "popcorn_wagon", "爆米花車", .ed1Common, .single, "#E24B4B", "#FFF6E0", "#F6C453", "砰的一聲，好心情就炸開了", popcornWagon),
        IsleSeriesArt(.carnival, "ticket_booth", "星星售票亭", .ed1Common, .single, "#F28482", "#FFF6E0", "#F6C453", "今日票價：關掉手機一小時", ticketBooth),
        IsleSeriesArt(.carnival, "balloon_seller", "氣球攤販", .ed1Common, .single, "#5BB8E0", "#FF8FA3", "#FFD166", "抓緊一點，快樂很輕", balloonSeller),
        IsleSeriesArt(.carnival, "ring_toss", "套圈圈攤", .ed1Common, .single, "#7B6FD6", "#FFF6E0", "#FF9F5A", "第一次沒中很正常，第十次會中", ringToss),
        IsleSeriesArt(.carnival, "swing_ride", "飛天鞦韆", .ed2Craft, .square, "#FFF1E6", "#4FB3BF", "#F6BD60", "雙腳離地的那一秒，什麼都不用想", swingRide),
        IsleSeriesArt(.carnival, "big_top", "紅白大馬戲團", .ed3Landmark, .block, "#E24B4B", "#FFF6E0", "#F6C453", "燈光暗下來，全場一起屏住呼吸", bigTop),
        IsleSeriesArt(.carnival, "candy_coaster", "糖果雲霄飛車", .ed4Wonder, .block, "#F472B6", "#7DD3FC", "#FDE68A", "爬升很慢，所以俯衝的時候才值得尖叫", candyCoaster),
        IsleSeriesArt(.carnival, "mirror_house", "鏡子迷宮", .ed2Craft, .duo, "#6C63C7", "#F9A8D4", "#FFE08A", "迷路也沒關係，到處都是你", mirrorHouse),
    ]

    private static func popcornWagon(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.08))
        for z in [Float(-0.19), 0.19] { s.at(-0.13, 0.145, z) { s.disc(0.11, 0.018, 0, 0, -0.009, c.main, seg: 18); s.disc(0.080, 0.022, 0, 0, -0.011, c.second, seg: 18); for i in 0..<4 { s.at(0, 0, 0, roll: Float(i) * .pi / 4) { s.box(0.014, 0.19, 0.026, 0, -0.095, 0, c.main, bevel: 0) } }; s.disc(0.026, 0.034, 0, 0, -0.017, c.gold, seg: 10) } }
        let b = s.block(0.56, 0.18, 0.34, 0.02, 0.12, 0, c.main)
        for side in [IsleSide.front, .back] { s.face(b, side) { s.sign(0, 0.045, 0.34, 0.09, c.second, c.main, strokes: 4) } }
        for side in [IsleSide.left, .right] { s.face(b, side) { s.box(0.24, 0.10, 0.010, 0, 0.04, 0, c.second, bevel: 0) } }
        s.box(0.60, 0.022, 0.38, 0.02, 0.30, 0, c.gold, bevel: 0.006)
        // 玻璃箱裡滿滿的爆米花
        for i in 0..<34 {
            let x: Float = -0.18 + IsleScenery.noise(i, 1) * 0.40, z: Float = -0.11 + IsleScenery.noise(i, 2) * 0.22
            s.ball(0.032, x, 0.345 + IsleScenery.noise(i, 3) * 0.07, z, IslePaint(1, 0.95 - IsleScenery.noise(i, 4) * 0.10, 0.74), seg: 6)
        }
        s.box(0.50, 0.25, 0.30, 0.02, 0.322, 0, c.glass, bevel: 0)
        for x in [Float(-0.235), 0.275] { for z in [Float(-0.155), 0.155] { s.cyl(0.011, 0.27, x, 0.32, z, c.gold, seg: 7) } }
        s.box(0.60, 0.028, 0.38, 0.02, 0.585, 0, c.main, bevel: 0.006)
        s.hip(0.58, 0.14, 0.36, 0.02, 0.612, 0, c.second, topW: 0.5, topD: 0.3)
        for i in 0..<5 { s.box(0.046, 0.030, 0.385, -0.212 + Float(i) * 0.116, 0.580, 0, c.second, bevel: 0) }
        s.box(0.24, 0.05, 0.10, 0.02, 0.750, 0, c.main, bevel: 0.006)
        s.star(0.060, 0.02, 0.860, 0, c.lit(c.accent, day: 0.3))
        s.cyl(0.009, 0.05, 0.02, 0.79, 0, c.gold, seg: 5)
        s.rod(V3(0.30, 0.27, -0.13), V3(0.41, 0.33, -0.13), 0.010, c.gold)
        s.rod(V3(0.30, 0.27, 0.13), V3(0.41, 0.33, 0.13), 0.010, c.gold)
        s.rod(V3(0.41, 0.33, -0.13), V3(0.41, 0.33, 0.13), 0.012, c.darkWood)
        s.cyl(0.011, 0.10, 0.24, 0.035, 0, c.iron, seg: 6)
        for (x, z) in [(Float(-0.24), Float(0.32)), (-0.33, 0.26)] {
            s.cone(0.026, 0.040, 0.075, x, 0.035, z, c.main, seg: 8)
            for i in 0..<5 { let a = Float(i) * 1.26; s.ball(0.018, x + cos(a) * 0.018, 0.118, z + sin(a) * 0.018, IslePaint(1, 0.92, 0.70), seg: 6) }
        }
    }

    private static func ticketBooth(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.08))
        s.cyl(0.30, 0.05, 0, 0.035, -0.06, c.gold, seg: 8)
        s.at(0, 0.085, -0.06, yaw: .pi / 8) { s.cyl(0.27, 0.20, 0, 0, 0, c.main, seg: 8); s.cyl(0.275, 0.022, 0, 0.19, 0, c.second, seg: 8); s.cyl(0.24, 0.24, 0, 0.20, 0, c.second, seg: 8) }
        for i in 0..<8 {
            s.at(0, 0.285, -0.06, yaw: Float(i) * .pi / 4) {
                s.at(0, 0, 0.222) { s.window(c, 0, 0.045, 0.125, 0.14, .arch, frame: c.main); s.box(0.16, 0.006, 0.005, 0, -0.10, 0.030, c.gold, bevel: 0) }
            }
        }
        s.at(0, 0.285, 0.20) { s.box(0.22, 0.016, 0.09, 0, -0.008, 0.02, c.gold, bevel: 0.004); s.box(0.06, 0.004, 0.03, -0.03, 0.008, 0.03, c.white, bevel: 0) }
        s.lathe([(0.315, 0), (0.300, 0.02), (0.20, 0.13), (0.085, 0.235), (0.035, 0.30)], 0, 0.525, -0.06, c.main, seg: 24, bands: [c.main, c.second, c.main, c.second, c.main, c.second, c.main, c.second, c.main, c.second, c.main, c.second])
        for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi; s.ball(0.018, cos(a) * 0.312, 0.530, -0.06 + sin(a) * 0.312, c.bulb, seg: 7) }
        s.star(0.085, 0, 0.905, -0.06, c.lit(c.accent, day: 0.3), thick: 0.024)
        // 排隊圍欄
        for x in [Float(-0.34), -0.14, 0.14, 0.34] { s.cyl(0.024, 0.010, x, 0.035, 0.36, c.gold, seg: 9); s.cyl(0.008, 0.14, x, 0.035, 0.36, c.gold, seg: 6); s.ball(0.014, x, 0.185, 0.36, c.gold, seg: 7) }
        for (a, b) in [(Float(-0.34), Float(-0.14)), (0.14, 0.34)] { s.rod(V3(a, 0.16, 0.36), V3((a + b) / 2, 0.125, 0.36), 0.009, c.vermilion); s.rod(V3((a + b) / 2, 0.125, 0.36), V3(b, 0.16, 0.36), 0.009, c.vermilion) }
        s.box(0.22, 0.006, 0.14, 0, 0.035, 0.30, c.vermilion, bevel: 0)
    }

    private static func balloonSeller(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(3.2)
        s.pad(.single, c.grass)
        s.cyl(0.34, 0.012, 0, 0.033, 0, c.sand, seg: 20)
        let b = s.block(0.40, 0.18, 0.24, 0.02, 0.10, 0.02, c.main)
        s.face(b) { s.sign(0, 0.04, 0.28, 0.10, c.white, c.second, strokes: 3) }
        for side in [IsleSide.right, .back, .left] { s.face(b, side) { s.box(b.width(side) * 0.7, 0.05, 0.010, 0, 0.06, 0, c.white, bevel: 0) } }
        for x in [Float(-0.12), 0.16] { for z in [Float(-0.11), 0.15] { s.disc(0.052, 0.022, x, 0.085, z - 0.011, c.ink, seg: 12) } }
        s.box(0.44, 0.018, 0.28, 0.02, 0.28, 0.02, c.accent, bevel: 0.004)
        s.cyl(0.05, 0.10, -0.08, 0.298, 0.02, c.second, seg: 10)
        s.cyl(0.03, 0.14, 0.14, 0.298, 0.04, c.steel, seg: 9)
        s.ball(0.03, 0.14, 0.44, 0.04, c.steel, seg: 8)
        let tones = [c.second, c.accent, c.main, IslePaint(0.62, 0.84, 0.52), IslePaint(0.74, 0.62, 0.94), IslePaint(0.99, 0.62, 0.40), c.white]
        s.moving(.bob(height: 0.035), 0.02, 0.60, 0.0) {
            for i in 0..<13 {
                let a = Float(i) * 2.399, r: Float = 0.055 + 0.050 * Float(i).squareRoot()
                let p = V3(cos(a) * r, 0.34 - r * 0.85 + Float(i % 3) * 0.05, sin(a) * r)
                s.rod(V3(-0.10, -0.22, 0.02), p - V3(0, 0.07, 0), 0.003, c.ink.shade(0.3), seg: 3)
                s.ball(0.066, p.x, p.y, p.z, tones[i % 7].finished(.gloss), sy: 1.18, seg: 11)
                s.cone(0.012, 0.004, 0.012, p.x, p.y - 0.088, p.z, tones[i % 7], seg: 5)
            }
        }
        s.bench(c, -0.28, 0.03, 0.28, yaw: 0.6, w: 0.20, c.second)
        s.lamp(c, 0.36, 0.03, -0.32, h: 0.34)
    }

    private static func ringToss(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.06))
        let back = s.block(0.76, 0.56, 0.05, 0, 0.035, -0.38, c.main)
        for side in [Float(-1), 1] { s.box(0.05, 0.50, 0.50, side * 0.355, 0.035, -0.16, c.main.shade(-0.08), bevel: 0.005) }
        for side in [IsleSide.back] { s.face(back, side) { for i in 0..<5 { s.star(0.055, -0.28 + Float(i) * 0.14, 0.18 + Float(i % 2) * 0.20, 0.004, c.accent, thick: 0.006) } } }
        for side in [Float(-1), 1] { s.at(side * 0.38, 0.28, -0.16, yaw: side * .pi / 2) { s.star(0.07, 0, 0, 0.002, c.accent, thick: 0.006) } }
        s.box(0.76, 0.18, 0.08, 0, 0.035, 0.10, c.second, bevel: 0.005)
        for i in 0..<5 { s.box(0.076, 0.18, 0.084, -0.304 + Float(i) * 0.152, 0.035, 0.10, c.main, bevel: 0) }
        s.box(0.80, 0.022, 0.13, 0, 0.215, 0.10, c.wood.shade(0.3), bevel: 0.004)
        for i in 0..<3 { s.box(0.64, 0.07 + Float(i) * 0.07, 0.10, 0, 0.035, -0.07 - Float(i) * 0.105, c.second.shade(Float(i) * -0.05), bevel: 0.004) }
        for i in 0..<3 { for k in 0..<5 {
            let x: Float = -0.25 + Float(k) * 0.125, y: Float = 0.105 + Float(i) * 0.07, z: Float = -0.07 - Float(i) * 0.105
            s.lathe([(0.017, 0), (0.019, 0.035), (0.008, 0.055), (0.008, 0.075)], x, y, z, [c.accent, IslePaint(0.45, 0.78, 0.60), c.pink, IslePaint(0.45, 0.70, 0.92)][(i + k) % 4].finished(.gloss), seg: 8)
            if (i * 5 + k) % 4 == 1 { s.ring(0.026, 0.005, x, y + 0.045, z, c.vermilion, flat: true, seg: 10) }
        } }
        // 掛著的獎品熊
        for (i, x) in [Float(-0.24), 0, 0.24].enumerated() {
            let fur = [IslePaint(0.80, 0.56, 0.36), c.pink, c.white][i], z: Float = -0.325
            s.ball(0.045, x, 0.44, z + 0.01, fur, seg: 9)
            s.ball(0.036, x, 0.505, z + 0.01, fur, seg: 9)
            for k in [Float(-1), 1] { s.ball(0.014, x + k * 0.026, 0.535, z + 0.01, fur, seg: 6); s.ball(0.015, x + k * 0.040, 0.455, z + 0.03, fur, seg: 6); s.ball(0.017, x + k * 0.025, 0.408, z + 0.03, fur, seg: 6); s.ball(0.005, x + k * 0.013, 0.512, z + 0.043, c.ink, seg: 4) }
        }
        s.at(0, 0, -0.40) { s.awning(0, 0.72, 0.84, 0.62, c.main, c.second, drop: 0.15) }
        s.box(0.84, 0.13, 0.022, 0, 0.59, -0.385, c.main, bevel: 0)
        for side in [Float(-1), 1] { s.cyl(0.012, 0.37, side * 0.37, 0.235, 0.12, c.gold, seg: 7) }
        for i in 0..<7 { s.ball(0.016, -0.36 + Float(i) * 0.12, 0.535, 0.222, c.bulb, seg: 6) }
        for i in 0..<3 { s.ring(0.034, 0.007, 0.28, 0.242 + Float(i) * 0.011, 0.10, [c.vermilion, c.gold, c.vermilion][i], flat: true, seg: 12) }
    }

    private static func swingRide(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(1.3)
        s.pad(.square, c.stone.shade(0.10))
        s.cyl(0.84, 0.05, 0, 0.035, 0, c.main, seg: 36)
        s.ring(0.84, 0.014, 0, 0.085, 0, c.accent, flat: true, seg: 36)
        s.cyl(0.30, 0.16, 0, 0.085, 0, c.second, seg: 24)
        s.cyl(0.32, 0.022, 0, 0.235, 0, c.accent, seg: 24)
        for i in 0..<8 { s.at(0, 0.10, 0, yaw: Float(i) * .pi / 4) { s.at(0, 0, 0.295) { s.star(0.055, 0, 0.065, 0.004, c.main, thick: 0.007) } } }
        s.lathe([(0.15, 0), (0.12, 0.10), (0.105, 0.55), (0.14, 0.66), (0.20, 0.72)], 0, 0.25, 0, c.main, seg: 20, bands: [c.main, c.second, c.main, c.second, c.main, c.second, c.main, c.second, c.main, c.second])
        s.moving(.spinY(symmetry: 12), 0, 0.99, 0) {
            s.cyl(0.55, 0.045, 0, 0, 0, c.second, seg: 24)
            s.lathe([(0.56, 0), (0.54, 0.03), (0.30, 0.13), (0.08, 0.23), (0.03, 0.30)], 0, 0.045, 0, c.main, seg: 24, bands: (0..<24).map { $0 % 2 == 0 ? c.main : c.accent })
            for i in 0..<12 {
                let a = Float(i) / 12 * 2 * .pi, d = V3(cos(a), 0, sin(a))
                s.ball(0.020, d.x * 0.555, 0.022, d.z * 0.555, c.bulb, seg: 7)
                let top = d * 0.50, seat = d * 0.74 + V3(0, -0.56, 0), side = V3(-sin(a), 0, cos(a)) * 0.030
                s.rod(top + side, seat + side + V3(0, 0.05, 0), 0.0035, c.steel, seg: 3)
                s.rod(top - side, seat - side + V3(0, 0.05, 0), 0.0035, c.steel, seg: 3)
                s.at(seat.x, seat.y, seat.z, yaw: -a) {
                    s.box(0.050, 0.012, 0.070, 0, 0, 0, [c.vermilion, c.gold, c.second][i % 3], bevel: 0)
                    s.box(0.010, 0.050, 0.070, 0.024, 0.006, 0, [c.vermilion, c.gold, c.second][i % 3], bevel: 0)
                    if i % 3 != 1 { s.cone(0.022, 0.016, 0.05, 0, 0.010, 0, [IslePaint(0.38, 0.62, 0.86), c.pink][i % 2], seg: 7); s.ball(0.018, 0, 0.075, 0, IslePaint(0.99, 0.86, 0.74), seg: 7) }
                }
            }
            s.ball(0.040, 0, 0.37, 0, c.gold, seg: 10)
        }
        for (x, z) in [(Float(-0.84), Float(-0.84)), (0.84, -0.84), (-0.84, 0.84)] { s.lamp(c, x, 0.035, z, h: 0.34) }
        let booth = s.block(0.20, 0.22, 0.18, 0.80, 0.035, 0.80, c.second)
        s.windows(booth, c, cols: 1, w: 0.10, h: 0.09, base: 0.10, .plain)
        s.hipRoof(booth, 0.10, c.accent, over: 0.03)
    }

    private static func bigTop(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.grass)
        s.at(-0.22, 0, -0.16) {
            let stripes = (0..<20).map { $0 % 2 == 0 ? c.main : c.second }
            s.cyl(0.79, 0.03, 0, 0.025, 0, c.sand, seg: 40)
            s.lathe([(0.74, 0), (0.74, 0.38)], 0, 0.05, 0, c.main, seg: 40, bands: stripes)
            s.lathe([(0.80, 0), (0.79, 0.02), (0.52, 0.28), (0.34, 0.40)], 0, 0.42, 0, c.main, seg: 40, bands: stripes)
            s.lathe([(0.34, 0), (0.34, 0.14)], 0, 0.82, 0, c.second, seg: 40)
            s.lathe([(0.39, 0), (0.38, 0.02), (0.20, 0.18), (0.05, 0.36)], 0, 0.94, 0, c.main, seg: 40, bands: stripes)
            s.ball(0.045, 0, 1.31, 0, c.gold, seg: 10)
            s.flag(0, 1.33, 0, c.gold, c.accent, h: 0.20)
            for i in 0..<20 { let a = Float(i) / 20 * 2 * .pi; s.ball(0.024, cos(a) * 0.80, 0.415, sin(a) * 0.80, c.bulb, seg: 7) }
            for i in 0..<20 { s.at(0, 0.40, 0, yaw: Float(i) / 20 * 2 * .pi + .pi / 20) { s.at(0, 0, 0.775) { s.polygon([V3(-0.10, 0, 0.01), V3(0, -0.085, 0.01), V3(0.10, 0, 0.01)], c.accent); s.polygon([V3(0.10, 0, 0.005), V3(0, -0.085, 0.005), V3(-0.10, 0, 0.005)], c.accent) } } }
        }
        // 大門
        let gate = s.block(0.62, 0.36, 0.20, -0.22, 0.035, 0.60, c.main)
        s.face(gate) {
            s.box(0.34, 0.27, 0.018, 0, 0, 0, c.gold, bevel: 0)
            s.box(0.30, 0.25, 0.024, 0, 0, 0, c.ink, bevel: 0)
            for k in [Float(-1), 1] { s.at(k * 0.115, 0, 0.012) { s.hip(0.10, 0.25, 0.03, 0, 0, 0, c.vermilion, topW: 0.5, topD: 1) } }
        }
        s.gableRoof(gate, 0.15, c.second, wall: c.accent, over: 0.05, alongZ: true)
        s.star(0.055, -0.22, 0.47, 0.712, c.lit(c.gold, day: 0.3))
        for x in [Float(-0.50), 0.06] { s.cyl(0.016, 0.52, x, 0.035, 0.74, c.gold, seg: 7); s.flag(x, 0.53, 0.74, c.gold, x < 0 ? c.accent : c.main, h: 0.13) }
        // 側邊小帳與大砲
        s.at(0.96, 0, -0.46) {
            let stripes = (0..<12).map { $0 % 2 == 0 ? IslePaint(0.36, 0.62, 0.86) : c.second }
            s.lathe([(0.30, 0), (0.30, 0.22)], 0, 0.03, 0, c.second, seg: 24, bands: stripes)
            s.lathe([(0.34, 0), (0.18, 0.15), (0.03, 0.32)], 0, 0.24, 0, c.second, seg: 24, bands: stripes)
            s.flag(0, 0.55, 0, c.gold, c.main, h: 0.14)
            s.at(0, 0.03, 0) { s.box(0.13, 0.18, 0.02, 0, 0, 0.298, c.ink, bevel: 0) }
        }
        s.at(0.86, 0.17, 0.44, yaw: 0.6, pitch: 0.75) { s.cone(0.085, 0.065, 0.34, 0, -0.10, 0, c.vermilion, seg: 16); s.cyl(0.078, 0.03, 0, 0.22, 0, c.gold, seg: 16); s.cyl(0.055, 0.006, 0, 0.249, 0, c.ink, seg: 14); s.ball(0.085, 0, -0.10, 0, c.vermilion, seg: 14) }
        for dx in [Float(-0.085), 0.085] { s.at(0.86 + dx * 0.82, 0.12, 0.44 - dx * 0.56, yaw: 0.6 + .pi / 2) { s.disc(0.085, 0.022, 0, 0, -0.011, c.gold, seg: 14); s.disc(0.03, 0.03, 0, 0, -0.015, c.main, seg: 10) } }
        // 大象踩球台
        s.at(0.42, 0.03, 0.78) { s.cone(0.10, 0.075, 0.09, 0, 0, 0, c.accent, seg: 14); s.ball(0.060, 0, 0.145, 0, c.main, seg: 12); s.ball(0.0606, 0, 0.145, 0, c.second, sx: 0.5, seg: 12) }
        for (x, z) in [(Float(-1.30), Float(0.78)), (1.30, 0.80), (1.32, 0.10), (-1.32, -0.82)] { s.lamp(c, x, 0.03, z, h: 0.40) }
        s.bulbs(V3(-1.30, 0.44, 0.78), V3(-0.50, 0.55, 0.74), 7, [c.bulb, c.pink, c.lantern], sag: 0.05)
        s.bulbs(V3(0.06, 0.55, 0.74), V3(1.30, 0.44, 0.80), 10, [c.bulb, c.pink, c.lantern], sag: 0.07)
        s.bench(c, -1.14, 0.03, 0.42, yaw: 0.3, w: 0.24, c.main)
        s.tree(c, 1.26, 0.03, -0.10, 0.9)
    }

    private static func candyCoaster(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, c.grass.shade(0.08))
        // 軌道中心線（封閉曲線）
        let count = 72
        func track(_ i: Int) -> V3 {
            let t = Float(i % count) / Float(count) * 2 * .pi
            let x: Float = -1.20 * cos(t), z: Float = 0.66 * sin(t) * (1 - 0.18 * cos(2 * t))
            let hill: Float = 0.52 * pow(max(0, cos(t - 0.55)), 2.2), bump: Float = 0.26 * pow(max(0, cos((t - 3.5) * 1.5)), 2), wave: Float = 0.16 * pow(max(0, cos((t - 4.9) * 2)), 2)
            return V3(x, 0.17 + hill * 1.6 + bump * 1.5 + wave, z)
        }
        for i in 0..<count {
            let p = track(i), q = track(i + 1), d = isleUnit(q - p)
            let flat = isleUnit(V3(d.z, 0, -d.x)) * 0.052
            s.rod(p + flat, q + flat, 0.013, c.main, seg: 6)
            s.rod(p - flat, q - flat, 0.013, c.main, seg: 6)
            s.rod(p - V3(0, 0.035, 0), q - V3(0, 0.035, 0), 0.015, c.main.shade(-0.15), seg: 6)
            s.rod(p + flat, p - flat, 0.007, c.white, seg: 4)
            s.rod(p + flat, p - V3(0, 0.035, 0), 0.006, c.white, seg: 4)
            s.rod(p - flat, p - V3(0, 0.035, 0), 0.006, c.white, seg: 4)
            if i % 3 == 0 {
                // 枴杖糖支架
                let n = max(1, Int((p.y - 0.06) / 0.07))
                for k in 0..<n { let h = (p.y - 0.065) / Float(n); s.cyl(0.018, h, p.x, 0.03 + Float(k) * h, p.z, k % 2 == 0 ? c.white : c.main, seg: 8) }
            }
        }
        // 列車
        for k in 0..<4 {
            let i = 16 + k * 2, p = track(i), q = track(i + 1), d = isleUnit(q - p)
            s.at(p.x, p.y + 0.012, p.z, yaw: atan2(-d.z, d.x)) { s.at(0, 0, 0, roll: asin(max(-1, min(1, d.y)))) {
                s.box(0.15, 0.065, 0.11, 0, 0, 0, [c.accent, c.second, IslePaint(0.60, 0.88, 0.62), c.accent][k], bevel: 0.016)
                s.box(0.11, 0.010, 0.075, 0, 0.062, 0, c.ink, bevel: 0)
                for side in [Float(-0.024), 0.024] { s.ball(0.022, -0.01, 0.094, side, IslePaint(0.99, 0.86, 0.74), seg: 8); s.rod(V3(0, 0.07, side), V3(0.015, 0.145, side), 0.007, [c.vermilion, IslePaint(0.38, 0.62, 0.86)][k % 2], seg: 5) }
                if k == 0 || k == 3 { s.ball(0.035, k == 3 ? 0.075 : -0.075, 0.035, 0, c.main, seg: 9) }
            } }
        }
        // 中央：杯子蛋糕車站
        s.at(0.10, 0.03, 0.0) {
            s.lathe([(0.22, 0), (0.28, 0.24)], 0, 0, 0, IslePaint(0.96, 0.76, 0.52), seg: 24, bands: (0..<24).map { $0 % 2 == 0 ? IslePaint(0.96, 0.76, 0.52) : IslePaint(0.88, 0.62, 0.40) })
            s.lathe([(0.31, 0), (0.33, 0.05), (0.26, 0.12), (0.27, 0.15), (0.17, 0.23), (0.18, 0.26), (0.06, 0.34), (0, 0.40)], 0, 0.23, 0, c.pink.shade(0.3), seg: 24)
            let frost: [(r: Float, y: Float)] = [(0.298, 0.085), (0.268, 0.145), (0.215, 0.198), (0.176, 0.252), (0.118, 0.302)]
            for i in 0..<25 { let a = Float(i) * 2.399, p = frost[i % 5]; s.ball(0.014, cos(a) * p.r, 0.23 + p.y, sin(a) * p.r, [c.accent, c.second, c.vermilion, IslePaint(0.60, 0.88, 0.62)][i % 4], seg: 5) }
            s.ball(0.065, 0, 0.66, 0, c.vermilion.finished(.gloss), seg: 12)
            s.at(0, 0, 0.245) { s.box(0.12, 0.17, 0.03, 0, 0, 0, c.white, bevel: 0.004); s.box(0.09, 0.15, 0.036, 0, 0, 0, c.main, bevel: 0) }
        }
        // 棒棒糖樹
        for (x, z, k, p) in [(Float(-0.62), Float(0.10), Float(1), c.second), (-0.40, -0.16, 0.8, c.accent), (0.62, 0.14, 0.9, c.main), (1.34, 0.82, 1.1, c.second), (-1.34, -0.82, 1.1, c.accent), (-1.32, 0.80, 0.9, c.main)] {
            s.cyl(0.012, 0.28 * k, x, 0.03, z, c.white, seg: 6)
            s.at(x, 0.03 + 0.36 * k, z, yaw: .pi / 4) { s.disc(0.105 * k, 0.04, 0, 0, -0.02, p, seg: 20); s.ring(0.070 * k, 0.008, 0, 0, 0.018, c.white, seg: 20); s.ring(0.034 * k, 0.008, 0, 0, 0.018, c.white, seg: 14) }
        }
        for i in 0..<9 { let a = Float(i) * 0.7; s.ball(0.045, 0.10 + cos(a) * 0.38, 0.05, sin(a) * 0.36, [c.main, c.second, c.accent][i % 3].finished(.gloss), sy: 0.8, from: 0.3, to: 1, seg: 9) }
    }

    private static func mirrorHouse(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.08))
        let b = s.block(1.66, 0.46, 0.52, 0, 0.035, -0.14, c.main)
        let mirror = IslePaint(0.72, 0.90, 0.98, glow: 0.12, finish: .metal)
        s.face(b) {
            for i in 0..<6 where i != 2 && i != 3 {
                let x: Float = -0.69 + Float(i) * 0.276
                s.box(0.17, 0.31, 0.020, x, 0.055, 0, c.gold, bevel: 0)
                s.box(0.14, 0.28, 0.026, x, 0.070, 0, mirror, bevel: 0)
                s.at(x - 0.02, 0.12, 0.014, roll: -0.5) { s.box(0.016, 0.16, 0.003, 0, 0, 0, c.white, bevel: 0) }
            }
            // 大嘴入口
            s.disc(0.19, 0.030, 0, 0.18, -0.002, c.second, seg: 24)
            s.box(0.38, 0.18, 0.031, 0, 0, 0, c.second, bevel: 0)
            s.disc(0.145, 0.036, 0, 0.18, -0.002, c.ink, seg: 24)
            s.box(0.29, 0.18, 0.037, 0, 0, 0, c.ink, bevel: 0)
            for i in 0..<4 { s.box(0.050, 0.045, 0.045, -0.087 + Float(i) * 0.058, 0.275, 0, c.white, bevel: 0.004) }
        }
        for side in [IsleSide.right, .left] { s.face(b, side) { s.box(0.24, 0.30, 0.020, 0, 0.06, 0, c.gold, bevel: 0); s.box(0.20, 0.26, 0.026, 0, 0.08, 0, mirror, bevel: 0) } }
        s.face(b, .back) { for i in 0..<6 { s.at(-0.69 + Float(i) * 0.276, 0.23, 0) { s.star(0.075, 0, 0, 0.002, c.accent, thick: 0.007) } } }
        s.box(1.72, 0.035, 0.58, 0, b.top, -0.14, c.accent, bevel: 0.006)
        for i in 0..<12 { s.ball(0.020, -0.80 + Float(i) * 0.1455, b.top + 0.018, 0.155, c.bulb, seg: 7) }
        for (x, r) in [(Float(-0.60), Float(0.20)), (0.60, 0.20)] { s.onion(r, x, b.top + 0.03, -0.14, c.second, tip: c.gold) }
        // 中央笑臉招牌
        s.at(0, b.top + 0.20, 0.02) {
            s.disc(0.23, 0.04, 0, 0, -0.02, c.accent, seg: 28)
            for k in [Float(-1), 1] { s.disc(0.050, 0.010, k * 0.085, 0.055, 0.018, c.white, seg: 14); s.disc(0.024, 0.016, k * 0.080, 0.050, 0.018, c.ink, seg: 10); s.disc(0.032, 0.008, k * 0.145, -0.035, 0.018, c.second, seg: 10) }
            for i in 0..<9 { let a = Float.pi * (1.16 + 0.085 * Float(i)); s.ball(0.014, cos(a) * 0.125, 0.015 + sin(a) * 0.125, 0.022, c.vermilion, seg: 6) }
            s.box(0.10, 0.10, 0.03, 0, -0.27, 0, c.gold, bevel: 0)
        }
        s.box(0.34, 0.006, 0.28, 0, 0.035, 0.28, c.vermilion, bevel: 0)
        for x in [Float(-0.24), 0.24] { s.cyl(0.010, 0.16, x, 0.035, 0.30, c.gold, seg: 6); s.ball(0.018, x, 0.20, 0.30, c.gold, seg: 7) }
        s.bush(c, -0.74, 0.035, 0.28, 0.07, flower: c.second)
        s.bush(c, 0.74, 0.035, 0.28, 0.07, flower: c.second)
    }
}
