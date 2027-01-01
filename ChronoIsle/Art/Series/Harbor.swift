import Foundation

/// 海角來信：燈塔、漁船與帶著鹽味的信。
extension IsleSeriesArt {
    static let harbor: [IsleSeriesArt] = [
        IsleSeriesArt(.harbor, "fisher_hut", "漁夫小屋", .ed1Common, .single, "#4F9DB8", "#E9E4D4", "#E76F51", "網補好了，明天的海就交給明天", fisherHut),
        IsleSeriesArt(.harbor, "bait_shop", "浮標雜貨舖", .ed1Common, .single, "#F4D58D", "#BF3B3B", "#3D8BA6", "什麼都賣一點，唯獨不賣著急", baitShop),
        IsleSeriesArt(.harbor, "red_trawler", "紅色拖網船", .ed1Common, .duo, "#C8433A", "#F7F3E8", "#2F6F8F", "繞了半個海灣，只為了載回晚餐", redTrawler),
        IsleSeriesArt(.harbor, "message_post", "漂流瓶郵局", .ed1Common, .single, "#FBF7EF", "#2F7FA3", "#E24B4B", "寫給未來的信，會在退潮時寄出", messagePost),
        IsleSeriesArt(.harbor, "beach_umbrella", "白沙午後", .ed1Common, .single, "#F4E4BC", "#FF7B6B", "#3FB8C4", "手機留在包包裡，腳印留在沙灘上", beachUmbrella),
        IsleSeriesArt(.harbor, "fish_market", "清晨魚市", .ed2Craft, .duo, "#3D8BA6", "#F7F3E8", "#F6BD60", "天還沒亮，這裡已經醒了", fishMarket),
        IsleSeriesArt(.harbor, "harbor_crane", "貨櫃碼頭", .ed3Landmark, .block, "#E8703A", "#33475B", "#F6C453", "把一件件小事裝好，就能出遠門", harborCrane),
        IsleSeriesArt(.harbor, "whale_tail", "鯨尾灣", .ed3Landmark, .square, "#4C6F91", "#BFE6EE", "#FFFFFF", "等得夠久的人，會看見海面揮了揮手", whaleTail),
    ]

    private static func fisherHut(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(0.92, 0.02, 0.92, 0, 0, 0, c.water, bevel: 0.006)
        for x in [Float(-0.32), 0, 0.32] { for z in [Float(-0.34), 0.30] { s.cyl(0.024, 0.16, x, 0.01, z, c.darkWood, seg: 7) } }
        for i in 0..<9 { s.box(0.084, 0.026, 0.80, -0.352 + Float(i) * 0.088, 0.14, -0.03, c.wood.shade(Float(i % 3) * 0.08), bevel: 0.003) }
        let b = s.block(0.50, 0.28, 0.42, -0.08, 0.166, -0.16, c.main)
        for side in IsleSide.allCases { s.face(b, side) { for i in 1..<7 { s.box(b.width(side), 0.005, 0.008, 0, Float(i) * 0.04, 0, c.main.shade(-0.14), bevel: 0) } } }
        s.face(b) { s.door(c, -0.10, 0.11, 0.19, c.second, step: false); s.window(c, 0.12, 0.09, 0.11, 0.10) }
        s.windows(b, c, cols: 2, w: 0.11, h: 0.10, base: 0.10, sides: [.right, .back, .left])
        s.gableRoof(b, 0.18, c.second.shade(-0.30), wall: c.main, over: 0.05, ribs: 6)
        s.chimney(-0.20, 0.52, -0.24, c.brick, h: 0.12)
        // 曬魚架
        for x in [Float(0.24), 0.36] { s.cyl(0.010, 0.26, x, 0.166, 0.14 - (x - 0.24) * 2.6, c.darkWood, seg: 6) }
        s.rod(V3(0.24, 0.415, 0.14), V3(0.36, 0.415, -0.172), 0.006, c.darkWood)
        for i in 0..<4 {
            let t = (Float(i) + 0.5) / 4
            s.ball(0.030, 0.24 + 0.12 * t, 0.365, 0.14 - 0.312 * t, c.steel, sx: 0.35, sy: 1.3, sz: 0.7, seg: 7)
        }
        s.ring(0.050, 0.016, 0.06, 0.245, 0.090, c.accent, seg: 16)
        s.box(0.006, 0.05, 0.006, 0.06, 0.29, 0.075, c.ink, bevel: 0)
        s.barrel(c, -0.32, 0.166, 0.14)
        s.crate(c, -0.18, 0.166, 0.24, c.steel, yaw: 0.2)
        // 小舟
        s.at(0.22, 0.02, 0.36, yaw: 0.1) { s.hull(0.36, 0.13, 0.06, c.accent, deck: c.wood) }
        for i in 0..<4 { s.box(0.10, 0.012, 0.018, 0.10, 0.02 + Float(i) * 0.036, 0.382, c.darkWood, bevel: 0) }
        for side in [Float(-1), 1] { s.box(0.012, 0.15, 0.014, 0.10 + side * 0.05, 0.01, 0.380, c.darkWood, bevel: 0) }
    }

    private static func baitShop(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.wood.shade(0.15))
        let b = s.block(0.66, 0.34, 0.50, 0, 0.035, -0.14, c.main)
        s.face(b) {
            s.door(c, 0.20, 0.12, 0.21, c.accent)
            s.window(c, -0.11, 0.10, 0.30, 0.14, .tall)
            s.awning(0, 0.315, 0.66, 0.15, c.second, c.white)
        }
        s.windows(b, c, cols: 2, w: 0.11, h: 0.12, base: 0.11, sides: [.right, .back, .left])
        s.parapet(b, c.second, floor: c.slate)
        s.box(0.44, 0.13, 0.030, 0, b.top + 0.03, 0.085, c.accent, bevel: 0.006)
        s.at(0, b.top + 0.045, 0.085) { s.sign(0, 0, 0.38, 0.10, c.cream, c.accent, out: 0.006, strokes: 4) }
        // 浮標掛在牆邊
        for i in 0..<4 {
            let z: Float = 0.02 - Float(i) * 0.10, paint = [c.second, c.accent, c.gold, c.white][i]
            s.box(0.05, 0.006, 0.006, 0.35, 0.285, z, c.ink, bevel: 0)
            s.cyl(0.003, 0.07, 0.372, 0.215, z, c.ink, seg: 4)
            s.lathe([(0.008, 0), (0.030, 0.025), (0.030, 0.06), (0.008, 0.085)], 0.372, 0.135, z, paint, seg: 9)
        }
        s.crate(c, -0.30, 0.035, 0.24, IslePaint(0.95, 0.55, 0.25))
        s.crate(c, -0.18, 0.035, 0.26, c.leaf)
        s.crate(c, -0.30, 0.080, 0.24)
        s.barrel(c, 0.36, 0.035, 0.24)
        // 船錨
        s.at(-0.02, 0.035, 0.36, pitch: -0.15) {
            s.rod(V3(0, 0.02, 0), V3(0, 0.17, 0), 0.009, c.iron)
            s.ring(0.018, 0.006, 0, 0.185, 0, c.iron, seg: 10)
            s.rod(V3(-0.04, 0.14, 0), V3(0.04, 0.14, 0), 0.007, c.iron)
            s.rod(V3(0, 0.02, 0), V3(0.065, 0.065, 0), 0.009, c.iron)
            s.rod(V3(0, 0.02, 0), V3(-0.065, 0.065, 0), 0.009, c.iron)
        }
        s.flag(-0.28, b.top + 0.04, -0.34, c.white, c.second, h: 0.18)
    }

    private static func redTrawler(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(1.92, 0.02, 0.92, 0, 0, 0, c.water, bevel: 0.006)
        for i in 0..<7 { s.box(0.13, 0.004, 0.012, -0.80 + Float(i) * 0.27, 0.02, (i % 2 == 0 ? 0.34 : -0.36), c.white, bevel: 0) }
        s.at(-0.02, 0.018, 0) {
            s.hull(1.46, 0.50, 0.17, c.main, deck: c.wood.shade(0.1), stern: 0.72, stripe: c.white)
        }
        let y: Float = 0.192
        // 船舷
        let rail: [(Float, Float)] = [(0.62, 0.075), (0.38, 0.165), (0.05, 0.215), (-0.50, 0.200), (-0.68, 0.150)]
        for side in [Float(-1), 1] {
            for i in 0..<(rail.count - 1) {
                let p = V3(rail[i].0, y + 0.07, rail[i].1 * side), q = V3(rail[i + 1].0, y + 0.07, rail[i + 1].1 * side)
                s.rod(p, q, 0.008, c.white, seg: 5)
                s.cyl(0.007, 0.07, p.x, y, p.z, c.white, seg: 5)
            }
            s.cyl(0.007, 0.07, -0.68, y, 0.15 * side, c.white, seg: 5)
        }
        let cabin = s.block(0.34, 0.24, 0.30, 0.14, y, 0, c.second)
        s.windows(cabin, c, cols: 2, w: 0.10, h: 0.09, base: 0.11, .plain, frame: c.accent)
        s.box(0.42, 0.024, 0.37, 0.14, cabin.top, 0, c.accent, bevel: 0.006)
        s.cyl(0.040, 0.13, 0.07, cabin.top + 0.02, -0.06, c.main, seg: 12)
        s.cyl(0.043, 0.030, 0.07, cabin.top + 0.10, -0.06, c.ink, seg: 12)
        s.smoke(0.07, cabin.top + 0.18, -0.06)
        // 吊桿與漁網
        s.cyl(0.016, 0.66, -0.20, y, 0, c.accent.shade(-0.2), seg: 7)
        s.rod(V3(-0.20, y + 0.30, 0), V3(-0.60, y + 0.52, 0), 0.011, c.accent.shade(-0.2))
        s.rod(V3(-0.20, y + 0.64, 0), V3(-0.60, y + 0.52, 0), 0.005, c.ink, seg: 4)
        s.rod(V3(-0.20, y + 0.64, 0), V3(0.66, y + 0.02, 0), 0.005, c.ink, seg: 4)
        s.rod(V3(-0.60, y + 0.52, 0), V3(-0.60, y + 0.21, 0), 0.005, c.ink, seg: 4)
        s.lathe([(0.03, 0), (0.095, 0.06), (0.080, 0.14), (0.01, 0.20)], -0.60, y + 0.02, 0, IslePaint(0.42, 0.66, 0.62), seg: 10)
        for i in 0..<3 { s.ring(0.090 - Float(abs(i - 1)) * 0.010, 0.005, -0.60, y + 0.055 + Float(i) * 0.04, 0, c.white, flat: true, seg: 12) }
        s.flag(-0.20, y + 0.62, 0, c.accent.shade(-0.2), c.main, h: 0.14)
        s.crate(c, -0.38, y, 0.10, c.steel)
        s.crate(c, -0.38, y, -0.10, c.steel)
        s.ball(0.035, 0.44, y + 0.03, 0.05, IslePaint(0.98, 0.55, 0.22), seg: 9)
        // 浮標
        s.cone(0.055, 0.030, 0.09, 0.80, 0.015, 0.30, c.main, seg: 10)
        s.ball(0.020, 0.80, 0.120, 0.30, c.bulb, seg: 7)
    }

    private static func messagePost(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.sand)
        let b = s.block(0.46, 0.32, 0.40, -0.14, 0.035, -0.16, c.main)
        s.face(b) { s.door(c, 0.09, 0.12, 0.20, c.second); s.window(c, -0.11, 0.10, 0.10, 0.11, .arch, frame: c.second) }
        s.windows(b, c, cols: 2, w: 0.10, h: 0.12, base: 0.11, .arch, sides: [.right, .back, .left], frame: c.second)
        s.hipRoof(b, 0.17, c.second, over: 0.05)
        // 巨大的漂流瓶
        s.at(0.20, 0.075, 0.18, yaw: -0.55) {
            s.at(0, 0.085, 0, roll: -.pi / 2 + 0.16) {
                s.cyl(0.046, 0.24, 0, -0.11, 0, c.cream, seg: 10)
                s.cyl(0.050, 0.020, 0, 0.0, 0, c.accent, seg: 10)
                s.lathe([(0.095, -0.20), (0.105, -0.17), (0.105, 0.08), (0.040, 0.17), (0.036, 0.23)], 0, 0, 0, IslePaint(0.55, 0.88, 0.84, alpha: 0.42, finish: .gloss), seg: 18)
                s.cyl(0.033, 0.055, 0, 0.215, 0, c.wood.shade(0.15), seg: 10)
            }
        }
        for (x, z, r) in [(Float(0.10), Float(0.30), Float(0.045)), (0.34, 0.16, 0.035), (0.24, 0.32, 0.028)] { s.ball(r, x, 0.045, z, c.sand.shade(-0.06), sy: 0.6, seg: 8) }
        // 郵筒
        s.cyl(0.052, 0.17, -0.30, 0.035, 0.24, c.accent, seg: 14)
        s.ball(0.052, -0.30, 0.205, 0.24, c.accent, from: 0.5, to: 1, seg: 14)
        s.box(0.055, 0.012, 0.012, -0.30, 0.165, 0.288, c.ink, bevel: 0)
        s.box(0.050, 0.040, 0.010, -0.30, 0.095, 0.289, c.white, bevel: 0)
        s.cyl(0.060, 0.018, -0.30, 0.035, 0.24, c.ink, seg: 14)
        // 信件風向標
        s.cyl(0.008, 0.20, -0.14, 0.52, -0.16, c.iron, seg: 6)
        s.box(0.13, 0.080, 0.012, -0.14, 0.70, -0.16, c.white, bevel: 0.003)
        s.at(-0.14, 0.70, -0.153) { s.polygon([V3(-0.060, 0.076, 0.002), V3(0, 0.032, 0.002), V3(0.060, 0.076, 0.002)], c.accent) }
        s.ball(0.022, 0.38, 0.045, 0.38, c.pink, sy: 0.5, seg: 7)
    }

    private static func beachUmbrella(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(0.92, 0.04, 0.92, 0, 0, 0, c.main)
        s.plate([(-0.46, 0.20), (-0.10, 0.30), (0.20, 0.22), (0.46, 0.34), (0.46, 0.46), (-0.46, 0.46)], 0.030, 0.016, c.water)
        for (x, z) in [(Float(-0.26), Float(0.30)), (0.02, 0.325), (0.30, 0.30)] { s.ball(0.055, x, 0.036, z, c.white, sx: 1.7, sy: 0.25, sz: 0.3, seg: 8) }
        s.at(-0.06, 0.04, -0.10, roll: 0.16) {
            s.cyl(0.012, 0.62, 0, 0, 0, c.white, seg: 7)
            s.parasol(0, 0.50, 0, 0.34, 0.15, c.second, c.white, seg: 12)
        }
        for (x, paint) in [(Float(-0.20), c.accent), (0.12, c.gold)] {
            s.at(x, 0.04, -0.04) {
                s.box(0.13, 0.020, 0.24, 0, 0.055, 0.06, c.wood.shade(0.3), bevel: 0.004)
                s.box(0.115, 0.014, 0.235, 0, 0.073, 0.06, paint.finished(.matte), bevel: 0.003)
                s.at(0, 0.062, -0.055, pitch: -0.75) { s.box(0.13, 0.17, 0.020, 0, 0, 0, c.wood.shade(0.3), bevel: 0.004); s.box(0.115, 0.165, 0.014, 0, 0.002, 0.014, paint.finished(.matte), bevel: 0.003) }
                for sx in [Float(-0.05), 0.05] { for z in [Float(-0.03), 0.16] { s.box(0.012, 0.06, 0.012, sx, 0, z, c.wood, bevel: 0) } }
            }
        }
        s.cyl(0.035, 0.06, -0.04, 0.04, 0.06, c.wood, seg: 9)
        s.cone(0.014, 0.022, 0.045, -0.04, 0.10, 0.06, IslePaint(0.99, 0.78, 0.36), seg: 8)
        s.cyl(0.003, 0.07, -0.035, 0.115, 0.06, c.second, seg: 4)
        s.ball(0.060, 0.34, 0.098, 0.10, c.white, seg: 12)
        s.ball(0.0606, 0.34, 0.098, 0.10, c.second, sx: 0.45, seg: 12)
        // 沙堡
        s.cone(0.10, 0.08, 0.06, 0.28, 0.04, -0.28, c.main.shade(-0.10), seg: 10)
        for (x, z) in [(Float(0.22), Float(-0.34)), (0.34, -0.34), (0.22, -0.22), (0.34, -0.22)] { s.cyl(0.026, 0.11, x, 0.04, z, c.main.shade(-0.06), seg: 8); s.cone(0.030, 0.002, 0.04, x, 0.15, z, c.main.shade(-0.14), seg: 8) }
        s.cyl(0.032, 0.12, 0.28, 0.09, -0.28, c.main.shade(-0.04), seg: 8)
        s.flag(0.28, 0.20, -0.28, c.white, c.second, h: 0.09)
        s.star(0.035, -0.34, 0.052, 0.12, IslePaint(0.98, 0.60, 0.30), thick: 0.010)
        s.at(-0.36, 0.04, -0.34, yaw: 0.3, pitch: -0.12) { s.ball(0.20, 0, 0.19, 0, c.accent, sx: 0.28, sz: 0.07, seg: 12); s.box(0.012, 0.34, 0.032, 0, 0.02, 0, c.white, bevel: 0) }
    }

    private static func fishMarket(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.02))
        let b = s.block(1.70, 0.42, 0.34, 0, 0.035, -0.26, c.second)
        s.windows(b, c, cols: 5, w: 0.15, h: 0.12, base: 0.24, .plain, sides: [.back], frame: c.main)
        for side in [IsleSide.right, .left] { s.face(b, side) { s.window(c, 0, 0.14, 0.13, 0.14, .cross, frame: c.main) } }
        // 鋸齒狀大棚
        for x in [Float(-0.84), -0.28, 0.28, 0.84] { s.box(0.030, 0.47, 0.030, x, 0.035, 0.34, c.main, bevel: 0.004) }
        s.box(1.74, 0.036, 0.036, 0, 0.49, 0.34, c.main, bevel: 0.004)
        for i in 0..<3 {
            let x: Float = -0.58 + Float(i) * 0.58
            s.at(x, 0.505, 0.02, yaw: .pi / 2) {
                s.prism([(-0.29, 0), (0.29, 0), (0.29, 0.03), (-0.20, 0.22), (-0.29, 0.22)], from: -0.43, to: 0.43, i % 2 == 0 ? c.main : c.main.shade(0.16))
                s.box(0.78, 0.10, 0.010, 0, 0.07, -0.293, c.window, bevel: 0)
            }
        }
        // 攤位：冰塊上的魚
        for i in 0..<3 {
            let x: Float = -0.58 + Float(i) * 0.58
            s.box(0.44, 0.13, 0.22, x, 0.035, 0.14, [c.main, c.accent, c.vermilion][i].finished(.matte), bevel: 0.008)
            s.box(0.42, 0.030, 0.20, x, 0.165, 0.14, c.snow, bevel: 0.008)
            for k in 0..<5 {
                let fx = x - 0.16 + Float(k) * 0.08, tone = [c.steel, IslePaint(0.96, 0.52, 0.40), IslePaint(0.42, 0.58, 0.74, finish: .gloss)][(k + i) % 3]
                s.ball(0.034, fx, 0.205, 0.13, tone, sx: 0.55, sy: 0.35, sz: 1.5, seg: 8)
                s.at(fx, 0.200, 0.075) { s.hip(0.030, 0.010, 0.022, 0, 0, 0, tone, topW: 0.6, topD: 0.6) }
            }
            s.ball(0.022, x, 0.42, 0.14, c.bulb, seg: 7)
            s.cyl(0.003, 0.10, x, 0.43, 0.14, c.ink, seg: 4)
            s.face(b) { s.sign(x, 0.20, 0.34, 0.11, c.cream, c.main, strokes: 4) }
        }
        s.crate(c, -0.78, 0.035, 0.38, c.snow)
        s.crate(c, 0.66, 0.035, 0.38, c.snow)
        s.crate(c, 0.66, 0.080, 0.38, c.steel, yaw: 0.15)
        s.barrel(c, 0.84, 0.035, 0.20)
        s.banner(-0.34, 0.035, 0.40, c.main, c.white, h: 0.28)
    }

    private static func harborCrane(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(2.92, 0.06, 1.30, 0, 0, -0.31, c.stone.shade(-0.06))
        s.box(2.92, 0.022, 0.62, 0, 0, 0.65, c.water, bevel: 0)
        for i in 0..<9 { s.cyl(0.026, 0.075, -1.36 + Float(i) * 0.34, 0, 0.345, c.ink, seg: 8) }
        for z in [Float(-0.02), 0.22] { s.box(2.86, 0.010, 0.022, 0, 0.06, z, c.iron, bevel: 0) }
        // 貨櫃堆
        let paints = [c.main, IslePaint(0.20, 0.55, 0.62), c.accent.finished(.matte), IslePaint(0.78, 0.26, 0.30), IslePaint(0.36, 0.62, 0.42), c.white]
        func container(_ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint) {
            let b = s.block(0.46, 0.17, 0.19, x, y, z, paint, bevel: 0.005)
            for side in [IsleSide.front, .back] { s.face(b, side) { for i in 0..<8 { s.box(0.018, 0.14, 0.008, -0.196 + Float(i) * 0.056, 0.015, 0, paint.shade(-0.12), bevel: 0) } } }
            s.face(b, .right) { s.box(0.006, 0.15, 0.008, 0, 0.01, 0, paint.shade(-0.3), bevel: 0); for k in [Float(-0.045), 0.045] { s.box(0.006, 0.15, 0.010, k, 0.01, 0, c.white, bevel: 0) } }
        }
        let layout: [(Int, Int, Int)] = [(0, 0, 0), (1, 0, 1), (2, 0, 2), (0, 1, 3), (1, 1, 4), (2, 1, 5), (0, 2, 1), (2, 0, 0), (1, 2, 2)]
        for (i, spot) in layout.enumerated() {
            let level = layout[..<i].filter { $0.0 == spot.0 && $0.1 == spot.1 }.count
            container(-1.14 + Float(spot.0) * 0.50, 0.06 + Float(level) * 0.172, -0.82 + Float(spot.1) * 0.215, paints[spot.2])
        }
        container(-1.14, 0.232, -0.82, paints[4])
        container(-1.14, 0.404, -0.82, paints[2])
        container(-0.64, 0.232, -0.605, paints[0])
        // 門型起重機
        let gx: Float = 0.72
        for x in [Float(-0.24), 0.24] {
            for z in [Float(-0.02), -0.72] {
                s.rod(V3(gx + x, 0.07, z), V3(gx + x * 0.8, 1.08, z), 0.030, c.main, seg: 6)
                s.box(0.10, 0.04, 0.07, gx + x, 0.06, z, c.ink, bevel: 0.006)
            }
            s.rod(V3(gx + x * 0.94, 0.42, -0.02), V3(gx + x * 0.94, 0.42, -0.72), 0.020, c.main)
            s.rod(V3(gx + x * 0.94, 0.42, -0.72), V3(gx + x * 0.81, 1.02, -0.02), 0.013, c.main)
        }
        for z in [Float(-0.02), -0.72] { s.rod(V3(gx - 0.21, 0.75, z), V3(gx + 0.21, 0.75, z), 0.018, c.main) }
        s.box(0.46, 0.06, 0.86, gx, 1.08, -0.37, c.main, bevel: 0.006)
        for x in [Float(-0.10), 0.10] { s.box(0.040, 0.060, 1.72, gx + x, 1.15, -0.02, c.main.shade(0.08), bevel: 0.004) }
        for i in 0..<7 { s.box(0.24, 0.016, 0.022, gx, 1.165, -0.80 + Float(i) * 0.26, c.main.shade(-0.12), bevel: 0) }
        s.rod(V3(gx, 1.14, -0.37), V3(gx, 1.56, -0.28), 0.026, c.main)
        for z in [Float(0.72), -0.82] { s.rod(V3(gx, 1.55, -0.28), V3(gx, 1.19, z), 0.008, c.ink, seg: 5) }
        let house = s.block(0.26, 0.16, 0.24, gx, 1.21, -0.58, c.white)
        s.windows(house, c, cols: 2, w: 0.08, h: 0.07, base: 0.06, .plain, frame: c.second)
        s.box(0.30, 0.020, 0.28, gx, house.top, -0.58, c.second)
        // 吊起的貨櫃
        s.box(0.18, 0.05, 0.14, gx, 1.10, 0.58, c.second, bevel: 0.006)
        for x in [Float(-0.06), 0.06] { s.rod(V3(gx + x, 1.11, 0.58), V3(gx + x * 2.6, 0.72, 0.58), 0.005, c.ink, seg: 4) }
        container(gx, 0.55, 0.58, paints[1])
        // 貨輪
        s.at(-0.10, 0.018, 0.66) {
            s.hull(1.66, 0.40, 0.16, c.second, deck: IslePaint(0.62, 0.34, 0.30), stern: 0.82, stripe: IslePaint(0.78, 0.26, 0.30))
        }
        container(0.14, 0.184, 0.66, paints[3])
        container(-0.34, 0.184, 0.66, paints[2])
        container(-0.34, 0.356, 0.66, paints[1])
        let bridge = s.block(0.20, 0.30, 0.28, -0.74, 0.184, 0.66, c.white)
        s.windows(bridge, c, cols: 2, w: 0.06, h: 0.05, base: 0.20, .plain, frame: c.second)
        s.box(0.24, 0.02, 0.32, -0.74, bridge.top, 0.66, c.main)
        s.cyl(0.035, 0.11, -0.78, bridge.top + 0.02, 0.66, c.main, seg: 10)
        s.lamp(c, 1.34, 0.06, 0.28, h: 0.36)
        s.lamp(c, -1.38, 0.06, 0.10, h: 0.36)
    }

    private static func whaleTail(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(1.92, 0.05, 1.92, 0, 0, 0, c.deepWater, bevel: 0.014)
        for (r, lift) in [(Float(0.78), Float(0.004)), (0.60, 0.010), (0.42, 0.016)] {
            s.ring(r, 0.012, -0.06, 0.050 + lift * 0.5, -0.06, c.second, flat: true, seg: 36)
        }
        let skin = c.main.finished(.gloss), x: Float = -0.06, z: Float = -0.06
        // 尾柄與尾鰭面向鏡頭方向，揮起來的樣子最清楚
        s.at(x, 0.02, z - 0.10, yaw: .pi / 4) {
            s.lathe([(0.23, 0), (0.185, 0.10), (0.140, 0.24), (0.105, 0.40), (0.080, 0.56), (0.066, 0.70), (0.050, 0.80)], 0, 0, 0, skin, seg: 20)
            for side in [Float(-1), 1] {
                let rim: [(Float, Float)] = [(0, 0.74), (0.10, 0.86), (0.24, 0.98), (0.42, 1.06), (0.66, 1.04), (0.60, 0.92), (0.46, 0.82), (0.28, 0.75), (0.12, 0.69), (0, 0.66)]
                let hub = (Float(0.26), Float(0.87))
                func bend(_ p: (Float, Float), _ out: Float) -> V3 { V3(side * p.0, p.1, out - p.0 * p.0 * 0.16) }
                for i in rim.indices {
                    let a = rim[i], b = rim[(i + 1) % rim.count]
                    let front = [bend(a, 0), bend(b, 0), bend(hub, 0.055)], back = [bend(b, 0), bend(a, 0), bend(hub, -0.055)]
                    s.polygon(side > 0 ? front.reversed() : front, skin.shade(0.10))
                    s.polygon(side > 0 ? back.reversed() : back, skin.shade(-0.08))
                }
            }
        }
        for i in 0..<10 {
            let a = Float(i) / 10 * 2 * .pi
            s.ball(0.045 + 0.02 * IsleScenery.noise(i, 3), x + cos(a) * 0.24, 0.055, z - 0.10 + sin(a) * 0.22, c.white, sy: 0.8, seg: 7)
        }
        // 賞鯨小船
        s.at(0.50, 0.045, 0.62, yaw: 0.35) {
            s.hull(0.50, 0.20, 0.09, c.white, deck: c.wood)
            s.box(0.13, 0.09, 0.12, -0.05, 0.096, 0, IslePaint(0.98, 0.62, 0.34), bevel: 0.008)
            s.box(0.16, 0.014, 0.15, -0.05, 0.186, 0, c.white, bevel: 0.004)
            s.cyl(0.006, 0.16, -0.17, 0.09, 0, c.darkWood, seg: 5)
            s.box(0.07, 0.04, 0.006, -0.135, 0.20, 0, c.vermilion, bevel: 0)
            s.ball(0.022, 0.10, 0.135, 0, IslePaint(0.99, 0.86, 0.74), seg: 8)
            s.cone(0.026, 0.016, 0.040, 0.10, 0.094, 0, c.accent.shade(-0.4), seg: 8)
        }
        for (px, pz, r) in [(Float(-0.74), Float(0.62), Float(0.11)), (-0.60, 0.74, 0.07), (0.76, -0.74, 0.12), (0.62, -0.80, 0.07)] { s.ball(r, px, 0.05 + r * 0.25, pz, c.stone.shade(-0.14), sy: 0.8, seg: 7) }
        // 海鳥
        s.ball(0.024, -0.74, 0.175, 0.62, c.white, sx: 1.4, seg: 7)
        s.ball(0.014, -0.71, 0.200, 0.62, c.white, seg: 6)
        for i in 0..<8 { s.box(0.12, 0.004, 0.014, -0.70 + Float(i) * 0.20, 0.050, 0.84 - Float(i % 3) * 0.10, c.second, bevel: 0) }
    }
}
