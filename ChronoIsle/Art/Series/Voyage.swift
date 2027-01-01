import Foundation

/// 遠行時刻：月台、跑道與一只塞太滿的行李箱。
extension IsleSeriesArt {
    static let voyage: [IsleSeriesArt] = [
        IsleSeriesArt(.voyage, "world_signpost", "指向遠方的路牌", .ed1Common, .single, "#B98552", "#3E8ED0", "#E5484D", "巴黎一萬公里，家：就在後面", signpost),
        IsleSeriesArt(.voyage, "camper_van", "露營廂型車", .ed1Common, .single, "#F4A55A", "#FFF6E5", "#4BA3A0", "把家開到哪裡，哪裡就是窗景", camperVan),
        IsleSeriesArt(.voyage, "luggage_tower", "行李箱小屋", .ed1Common, .single, "#9C6239", "#3F7F8C", "#F2C14E", "每一張貼紙，都是一段沒滑手機的路", luggageTower),
        IsleSeriesArt(.voyage, "bike_rental", "單車出租站", .ed1Common, .single, "#58B09C", "#FFF6E5", "#F26B5B", "租一小時，通常會騎三小時", bikeRental),
        IsleSeriesArt(.voyage, "country_station", "小鎮車站", .ed1Common, .duo, "#F3E3C3", "#B4532A", "#3F7F5F", "一天只有六班車，所以每一班都很重要", countryStation),
        IsleSeriesArt(.voyage, "route_gas", "公路加油站", .ed2Craft, .duo, "#F8FAFC", "#E5484D", "#3BA7A0", "加滿油，也加滿一杯咖啡", routeGas),
        IsleSeriesArt(.voyage, "sea_plane", "水上飛機", .ed2Craft, .square, "#FDF6E3", "#E85D3A", "#F2C14E", "跑道是一整片海", seaPlane),
        IsleSeriesArt(.voyage, "control_tower", "塔台", .ed2Craft, .single, "#EEF2F6", "#E5484D", "#3E8ED0", "看著所有人起飛，也看著所有人回來", controlTower),
        IsleSeriesArt(.voyage, "ocean_liner", "遠洋郵輪", .ed3Landmark, .quad, "#1F2F4D", "#F8FAFC", "#E5484D", "沒有訊號的十四天，是最貴的行程", oceanLiner),
        IsleSeriesArt(.voyage, "sky_harbor", "天際機場", .ed4Wonder, .quad, "#F8FAFC", "#2F7DD1", "#F2C14E", "登機門已經開了，請把手機調成飛航模式", skyHarbor),
    ]

    private static func person(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ coat: IslePaint, _ k: Float = 1, hat: IslePaint? = nil) {
        s.at(x, y, z) { s.cone(0.034 * k, 0.024 * k, 0.095 * k, 0, 0, 0, coat, seg: 9); s.ball(0.027 * k, 0, 0.118 * k, 0, IslePaint(0.99, 0.86, 0.74), seg: 9); s.ball(0.029 * k, 0, 0.126 * k, -0.005 * k, hat ?? c.darkWood, sy: 0.85, seg: 9) }
    }

    private static func suitcase(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float, _ paint: IslePaint, yaw: Float = 0) {
        s.at(x, y, z, yaw: yaw) { s.box(w, h, d, 0, 0, 0, paint, bevel: min(h, d) * 0.14); for k in [Float(-0.27), 0.27] { s.box(w * 0.055, h + 0.004, d + 0.006, w * k, -0.001, 0, paint.shade(-0.3), bevel: 0); s.box(w * 0.07, h * 0.14, d + 0.012, w * k, h * 0.58, 0, c.gold, bevel: 0) }; s.box(w * 0.22, h * 0.10, 0.014, 0, h * 0.56, d / 2 + 0.005, paint.shade(-0.35), bevel: 0.003) }
    }

    private static func signpost(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        s.cyl(0.20, 0.008, 0, 0.033, 0, c.sand, seg: 18); s.cyl(0.10, 0.035, -0.02, 0.034, -0.04, c.stone, seg: 9)
        s.cyl(0.020, 0.90, -0.02, 0.05, -0.04, c.wood, seg: 8); s.ball(0.034, -0.02, 0.97, -0.04, c.gold, seg: 10)
        for (i, p) in [(Float(0.84), Float(0.30), c.second, Float(1)), (0.74, -0.45, c.accent, -1), (0.64, 0.75, c.gold.finished(.matte), 1), (0.54, -0.15, IslePaint(0.42, 0.70, 0.50), -1), (0.44, 0.15, c.white, 1)].enumerated() {
            s.at(-0.02, p.0, -0.04, yaw: p.1) { let dir = p.3, l: Float = 0.27 - Float(i % 3) * 0.025
                s.at(0, 0, 0.030) { let near: [V3] = [V3(-0.06 * dir, 0, 0.007), V3(l * dir, 0, 0.007), V3((l + 0.05) * dir, 0.036, 0.007), V3(l * dir, 0.072, 0.007), V3(-0.06 * dir, 0.072, 0.007)], far = near.map { $0 - V3(0, 0, 0.014) }
                    s.polygon(dir > 0 ? near : near.reversed(), p.2); s.polygon(dir > 0 ? far.reversed() : far, p.2.shade(-0.1))
                    for k in near.indices { let m = (k + 1) % near.count, q = [near[m], near[k], far[k], far[m]]; s.polygon(dir > 0 ? q : q.reversed(), p.2.shade(-0.15)) }
                    s.at(l * 0.42 * dir, 0.010, 0.003) { s.sign(0, 0, l * 0.78, 0.052, p.2, p.2.r + p.2.g > 1.5 ? c.ink : c.white, out: 0, strokes: 4) } } }
        }
        suitcase(s, c, 0.24, 0.034, 0.22, 0.20, 0.14, 0.085, IslePaint(0.68, 0.40, 0.24), yaw: -0.3); suitcase(s, c, 0.25, 0.174, 0.22, 0.14, 0.09, 0.07, c.accent, yaw: 0.1)
        person(s, c, 0.04, 0.034, 0.26, c.accent, 1.2, hat: c.gold.finished(.matte)); s.box(0.06, 0.07, 0.035, 0.04, 0.072, 0.215, c.second, bevel: 0.008)
        s.ball(0.10, -0.34, 0.05, 0.28, c.stone, sy: 0.65, seg: 9); IsleScenery.flowers(s, -0.22, 0.034, 0.34, c.pink); s.tree(c, -0.32, 0.034, -0.32, 0.95); s.bush(c, 0.36, 0.034, -0.34, 0.07, flower: c.white)
    }

    private static func camperVan(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        let x: Float = -0.02, z: Float = -0.12
        for dx in [Float(-0.20), 0.20] { for side in [Float(-1), 1] { let wz = z + side * 0.140; s.disc(0.068, 0.040, x + dx, 0.100, side > 0 ? wz : wz - 0.040, c.ink, seg: 16); s.disc(0.038, 0.046, x + dx, 0.100, side > 0 ? wz : wz - 0.046, c.steel, seg: 12); s.disc(0.016, 0.052, x + dx, 0.100, side > 0 ? wz : wz - 0.052, c.main, seg: 10) } }
        s.box(0.70, 0.15, 0.32, x, 0.080, z, c.main, bevel: 0.035); s.box(0.708, 0.018, 0.326, x, 0.200, z, c.second, bevel: 0.006)
        s.box(0.66, 0.20, 0.305, x - 0.006, 0.212, z, c.second, bevel: 0.040)
        for side in [Float(1), -1] { s.at(x, 0.248, z, yaw: side > 0 ? 0 : .pi) { s.at(0, 0, 0.1525) { for i in 0..<4 { s.box(0.118, 0.095, 0.010, -0.222 + Float(i) * 0.148, 0, 0, c.ink, bevel: 0.004); s.box(0.102, 0.080, 0.014, -0.222 + Float(i) * 0.148, 0.008, 0, c.window, bevel: 0) } } } }
        s.at(x + 0.324, 0.246, z, yaw: .pi / 2) { s.box(0.25, 0.105, 0.010, 0, 0, 0, c.ink, bevel: 0.004); for k in [Float(-0.061), 0.061] { s.box(0.112, 0.090, 0.014, k, 0.008, 0, c.window, bevel: 0) } }
        s.at(x + 0.350, 0.10, z, yaw: .pi / 2) { for k in [Float(-0.105), 0.105] { s.disc(0.034, 0.012, k, 0.055, -0.002, c.steel, seg: 14); s.disc(0.025, 0.018, k, 0.055, -0.002, c.bulb, seg: 12) }; s.disc(0.042, 0.010, 0, 0.060, -0.002, c.second, seg: 16); s.box(0.30, 0.026, 0.026, 0, -0.018, 0, c.steel, bevel: 0.006) }
        s.at(x - 0.350, 0.12, z, yaw: -.pi / 2) { for k in [Float(-0.12), 0.12] { s.box(0.022, 0.045, 0.012, k, 0.02, 0, c.vermilion, bevel: 0) }; s.box(0.30, 0.026, 0.026, 0, -0.038, 0, c.steel, bevel: 0.006) }
        // 上掀車頂、衝浪板
        s.at(x - 0.02, 0.412, z - 0.12, pitch: -0.30) { s.box(0.42, 0.022, 0.27, 0, 0, 0.13, c.main, bevel: 0.006) }; for side in [Float(-1), 1] { s.polygon([V3(x - 0.02 + side * 0.195, 0.41, z - 0.11), V3(x - 0.02 + side * 0.195, 0.41, z + 0.12), V3(x - 0.02 + side * 0.195, 0.488, z + 0.12)], c.accent); s.polygon([V3(x - 0.02 + side * 0.195, 0.488, z + 0.12), V3(x - 0.02 + side * 0.195, 0.41, z + 0.12), V3(x - 0.02 + side * 0.195, 0.41, z - 0.11)], c.accent) }; s.box(0.39, 0.078, 0.008, x - 0.02, 0.410, z + 0.120, c.accent, bevel: 0)
        // 側邊遮陽棚與露營桌
        s.at(x - 0.02, 0.0, z + 0.150) { s.awning(0, 0.40, 0.46, 0.25, c.accent, c.second, drop: 0.07) }; for dx in [Float(-0.235), 0.215] { s.cyl(0.006, 0.300, x - 0.02 + dx, 0.034, z + 0.392, c.steel, seg: 5) }
        s.table(c, -0.10, 0.034, 0.24, c.wood.shade(0.3), r: 0.062); s.cyl(0.014, 0.026, -0.12, 0.112, 0.24, c.accent, seg: 8); s.ball(0.016, -0.07, 0.122, 0.25, c.bulb, seg: 7)
        s.ring(0.055, 0.018, 0.28, 0.040, 0.32, c.stone, flat: true, seg: 9); for i in 0..<3 { let a = Float(i) * 2.1; s.rod(V3(0.28 + cos(a) * 0.04, 0.045, 0.32 + sin(a) * 0.04), V3(0.28, 0.09, 0.32), 0.010, c.darkWood) }; s.cone(0.026, 0.002, 0.075, 0.28, 0.050, 0.32, c.lit(IslePaint(1, 0.58, 0.20), day: 0.6), seg: 7)
        s.at(-0.37, 0.034, 0.30, roll: 0.12) { s.ball(0.045, 0, 0.17, 0, c.accent.shade(0.3), sy: 3.8, sz: 0.28, seg: 14); s.box(0.008, 0.30, 0.028, 0, 0.02, 0, c.second, bevel: 0) }
        s.bush(c, 0.40, 0.034, -0.40, 0.05)
    }

    private static func luggageTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.cream.shade(-0.06))
        suitcase(s, c, 0, 0.034, -0.10, 0.70, 0.36, 0.44, c.main); suitcase(s, c, 0.05, 0.394, -0.12, 0.54, 0.25, 0.34, c.second, yaw: -0.12); suitcase(s, c, -0.04, 0.644, -0.11, 0.36, 0.17, 0.25, c.accent.shade(0.1), yaw: 0.16)
        s.cyl(0.13, 0.085, -0.02, 0.814, -0.11, c.cream, seg: 20); s.cyl(0.134, 0.018, -0.02, 0.880, -0.11, c.accent, seg: 20); s.cyl(0.136, 0.014, -0.02, 0.825, -0.11, c.vermilion, seg: 20)
        let b = IsleBlock(w: 0.70, h: 0.36, d: 0.44, x: 0, y: 0.034, z: -0.10)
        s.face(b) { s.at(0, 0, 0.006) { s.door(c, -0.06, 0.13, 0.20, c.vermilion, arch: true); s.window(c, 0.095, 0.10, 0.08, 0.10, .round, frame: c.gold); s.window(c, 0.28, 0.12, 0.08, 0.10, .round, frame: c.gold); s.window(c, -0.27, 0.12, 0.08, 0.10, .round, frame: c.gold) } }
        // 旅行貼紙
        for (side, list) in [(IsleSide.right, [(Float(-0.10), Float(0.22), 0), (0.06, 0.10, 1)]), (.left, [(Float(0.08), Float(0.20), 2), (-0.06, 0.08, 0)]), (.back, [(Float(-0.14), Float(0.20), 1), (0.05, 0.12, 2), (0.27, 0.24, 0)])] { s.face(b, side) { for p in list { s.disc(0.052, 0.008, p.0, p.1, 0, [c.second, c.accent, c.vermilion][p.2], seg: 16); s.disc(0.036, 0.011, p.0, p.1, 0, c.cream, seg: 14); s.star(0.022, p.0, p.1, 0.011, [c.vermilion, c.second, c.accent][p.2], thick: 0.004) } } }
        s.at(0.05, 0.394, -0.12, yaw: -0.12) { s.at(0, 0, 0.172) { s.window(c, -0.02, 0.06, 0.11, 0.11, .cross, frame: c.cream); s.disc(0.040, 0.008, 0.20, 0.07, 0, c.accent, seg: 14); s.box(0.08, 0.05, 0.008, -0.20, 0.08, 0, c.vermilion, bevel: 0) } }
        s.at(-0.04, 0.644, -0.11, yaw: 0.16) { s.at(0, 0, 0.127) { s.window(c, 0, 0.035, 0.07, 0.07, .plain, frame: c.cream) } }
        s.smoke(0.03, 0.98, -0.11)
        // 梯子、雨傘、地球儀
        for k in [Float(-0.035), 0.035] { s.rod(V3(0.405 + k * 0.3, 0.036, 0.12 + k), V3(0.335 + k * 0.1, 0.44, 0.02 + k), 0.008, c.wood) }; for i in 0..<5 { let t = (Float(i) + 0.6) / 5.4; s.rod(V3(0.405 - 0.07 * t - 0.01, 0.036 + 0.404 * t, 0.12 - 0.10 * t - 0.035), V3(0.405 - 0.07 * t + 0.01, 0.036 + 0.404 * t, 0.12 - 0.10 * t + 0.035), 0.006, c.wood, seg: 5) }
        s.cyl(0.045, 0.014, -0.28, 0.034, 0.28, c.wood, seg: 12); s.cyl(0.008, 0.05, -0.28, 0.045, 0.28, c.gold, seg: 6); s.ball(0.060, -0.28, 0.150, 0.28, IslePaint(0.40, 0.68, 0.86), seg: 14); for (a, h, r) in [(Float(0.4), Float(0.02), Float(0.030)), (1.6, -0.01, 0.026), (2.9, 0.02, 0.032), (4.4, 0.0, 0.028)] { s.ball(r, -0.28 + cos(a) * 0.036, 0.150 + h, 0.28 + sin(a) * 0.036, c.leaf, seg: 8) }; s.at(-0.28, 0.150, 0.28, yaw: 0.6, roll: 0.4) { s.ring(0.070, 0.005, 0, 0, 0, c.gold, seg: 20) }
        for i in 0..<4 { s.box(0.14, 0.004, 0.05, -0.05 + Float(i % 2) * 0.02, 0.034, 0.18 + Float(i) * 0.065, c.stone, bevel: 0) }; s.pot(c, 0.20, 0.034, 0.24, 1.5, c.vermilion)
    }

    private static func bicycle(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ yaw: Float, _ paint: IslePaint) {
        s.at(x, 0.034, z, yaw: yaw) { let r: Float = 0.062, a: Float = -0.085, b: Float = 0.085
            for wx in [a, b] { s.ring(r, 0.006, wx, r + 0.004, 0, c.ink, seg: 18); for i in 0..<3 { s.at(wx, r + 0.004, 0, roll: Float(i) * 1.047) { s.box(0.0025, r * 2, 0.0025, 0, -r, 0, c.steel, bevel: 0) } } }
            let h0 = V3(a, r, 0), h1 = V3(b, r, 0), crank = V3(-0.010, r - 0.004, 0), seat = V3(-0.040, 0.150, 0), head = V3(0.060, 0.155, 0)
            for (p, q) in [(h0, crank), (crank, seat), (h0, seat), (seat, head), (crank, head), (head, h1)] { s.rod(p, q, 0.006, paint, seg: 5) }
            s.rod(seat, seat + V3(-0.005, 0.022, 0), 0.005, c.steel); s.box(0.045, 0.012, 0.026, seat.x - 0.006, 0.170, 0, c.ink, bevel: 0.004); s.rod(head, head + V3(-0.006, 0.035, 0), 0.005, c.steel); s.rod(head + V3(-0.006, 0.035, -0.035), head + V3(-0.006, 0.035, 0.035), 0.005, c.ink); s.box(0.045, 0.036, 0.055, b + 0.006, 0.140, 0, c.wood.shade(0.3), bevel: 0.003); s.disc(0.016, 0.008, crank.x, crank.y, -0.004, c.steel, seg: 10) }
    }

    private static func bikeRental(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.12))
        let b = s.block(0.58, 0.34, 0.28, -0.08, 0.034, -0.24, c.main)
        s.face(b) { s.box(0.30, 0.15, 0.014, -0.09, 0.14, 0, c.ink, bevel: 0); s.box(0.27, 0.13, 0.018, -0.09, 0.15, 0, c.lit(IslePaint(0.98, 0.86, 0.62), day: 0.12), bevel: 0); s.box(0.34, 0.016, 0.07, -0.09, 0.132, 0.01, c.wood.shade(0.3), bevel: 0.003); s.door(c, 0.19, 0.11, 0.22, c.second); s.ball(0.028, -0.10, 0.215, 0.014, IslePaint(0.99, 0.86, 0.74), sz: 0.5, seg: 9); s.box(0.07, 0.055, 0.022, -0.10, 0.148, 0, c.accent, bevel: 0); s.at(0, 0, 0.0) { s.awning(0, 0.335, 0.58, 0.14, c.accent, c.second, drop: 0.06) } }
        s.windows(b, c, cols: 1, w: 0.12, h: 0.12, base: 0.13, .plain, sides: [.right, .left, .back], frame: c.second); s.parapet(b, c.second, floor: c.slate, h: 0.035)
        // 屋頂大車輪招牌
        s.at(-0.08, b.top + 0.155, -0.22) { s.ring(0.135, 0.016, 0, 0, 0, c.ink, seg: 26); s.ring(0.115, 0.006, 0, 0, 0, c.steel, seg: 24); for i in 0..<6 { s.at(0, 0, 0, roll: Float(i) * .pi / 6) { s.box(0.005, 0.25, 0.005, 0, -0.125, 0, c.steel, bevel: 0) } }; s.disc(0.026, 0.03, 0, 0, -0.015, c.accent, seg: 12) }
        s.box(0.10, 0.022, 0.06, -0.08, b.top + 0.010, -0.22, c.ink, bevel: 0.003)
        for (i, p) in [c.accent, c.gold.finished(.matte), IslePaint(0.30, 0.54, 0.84), c.main].enumerated() { bicycle(s, c, -0.25 + Float(i) * 0.145, 0.16, 1.15, p); s.box(0.012, 0.10, 0.012, -0.30 + Float(i) * 0.145, 0.034, 0.275, c.steel, bevel: 0) }
        s.rod(V3(-0.32, 0.125, 0.275), V3(0.15, 0.125, 0.275), 0.008, c.steel); s.tree(c, 0.34, 0.034, -0.30, 0.82); s.lamp(c, 0.39, 0.034, 0.10, h: 0.38); s.at(0.33, 0.034, 0.36, yaw: -0.3) { s.box(0.12, 0.15, 0.016, 0, 0, 0, c.ink, bevel: 0.003); s.sign(0, 0.016, 0.10, 0.12, c.second, c.main, strokes: 2) }
    }

    private static func countryStation(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass)
        s.box(1.96, 0.018, 0.30, 0, 0.030, 0.31, IslePaint(0.56, 0.54, 0.52), bevel: 0); for i in 0..<16 { s.box(0.040, 0.012, 0.25, -0.91 + Float(i) * 0.1213, 0.047, 0.31, c.darkWood, bevel: 0) }; for k in [Float(0.235), 0.385] { s.box(1.94, 0.018, 0.016, 0, 0.056, k, c.steel, bevel: 0) }
        let p = s.block(1.80, 0.075, 0.24, 0, 0.030, 0.02, c.stone.shade(0.08)); s.box(1.80, 0.004, 0.022, 0, p.top, 0.115, c.gold.finished(.matte), bevel: 0)
        let b = s.block(0.94, 0.36, 0.34, -0.22, 0.034, -0.27, c.main)
        for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.01, 0.10, 0.012, 0, 0, 0, c.second.shade(-0.1), bevel: 0); for k in [Float(-1), 1] { s.box(0.026, 0.36, 0.014, k * (b.width(side) / 2 - 0.012), 0, 0, c.accent, bevel: 0) } } }
        s.face(b) { s.slidingDoor(c, 0, 0.18, 0.23, frame: c.accent); for x in [Float(-0.29), 0.29] { s.window(c, x, 0.14, 0.15, 0.13, .cross, frame: c.accent) } }
        s.windows(b, c, cols: 3, w: 0.13, h: 0.13, base: 0.14, .cross, sides: [.back], frame: c.accent); s.windows(b, c, cols: 1, w: 0.13, h: 0.13, base: 0.14, .cross, sides: [.right, .left], frame: c.accent)
        s.gableRoof(b, 0.20, c.second, wall: c.main, over: 0.07, ribs: 11)
        // 鐘面山牆
        s.at(-0.22, b.top + 0.02, -0.12) { s.box(0.22, 0.12, 0.12, 0, 0, 0, c.main, bevel: 0.003); s.gable(0.27, 0.10, 0.20, 0, 0.12, 0.0, c.second.shade(0.08), wall: c.main, alongZ: true); s.at(0, 0.085, 0.060) { s.disc(0.050, 0.010, 0, 0, 0, c.accent, seg: 18); s.disc(0.040, 0.015, 0, 0, 0, c.white, seg: 18); s.box(0.006, 0.030, 0.018, 0, 0, 0, c.ink, bevel: 0); s.box(0.022, 0.006, 0.018, 0.010, -0.003, 0, c.ink, bevel: 0) } }
        // 月台棚、長椅、站牌
        for x in [Float(0.38), 0.62, 0.86] { s.cyl(0.011, 0.34, x, p.top, -0.04, c.accent, seg: 7); s.rod(V3(x, p.top + 0.26, -0.04), V3(x, p.top + 0.335, 0.05), 0.007, c.accent) }; s.at(0.62, p.top + 0.34, 0.0, pitch: 0.10) { s.box(0.62, 0.018, 0.26, 0, 0, 0, c.second, bevel: 0.003); for i in 0..<8 { s.box(0.008, 0.024, 0.26, -0.28 + Float(i) * 0.08, 0, 0, c.second.shade(0.2), bevel: 0) } }; s.bench(c, 0.52, p.top, -0.03, w: 0.22, c.wood.shade(0.1))
        for x in [Float(-0.80), -0.62] { s.cyl(0.007, 0.16, x, p.top, 0.0, c.ink, seg: 5) }; s.box(0.24, 0.085, 0.014, -0.71, p.top + 0.085, 0.0, c.white, bevel: 0); s.at(-0.71, p.top + 0.085, 0.004) { s.sign(0, 0.010, 0.22, 0.066, c.white, c.accent, strokes: 3) }
        person(s, c, 0.72, p.top, 0.02, IslePaint(0.34, 0.50, 0.76)); suitcase(s, c, 0.80, p.top, 0.03, 0.055, 0.060, 0.030, c.vermilion); person(s, c, -0.02, p.top, 0.02, IslePaint(0.20, 0.30, 0.46), 1, hat: IslePaint(0.20, 0.30, 0.46))
        for x in [Float(-0.50), 0.16] { s.pot(c, x, p.top, -0.05, 1.2, c.pink) }
        // 號誌與樹
        s.cyl(0.010, 0.52, 0.90, 0.034, 0.44, c.ink, seg: 6); s.at(0.90, 0.50, 0.44, roll: 0.5) { s.box(0.15, 0.032, 0.012, -0.075, 0, 0, c.vermilion, bevel: 0) }; s.ball(0.016, 0.90, 0.46, 0.452, c.lit(IslePaint(0.4, 0.9, 0.6), day: 0.4), seg: 7); s.tree(c, 0.46, 0.034, -0.34, 0.95); s.tree(c, 0.80, 0.034, -0.32, 1.0); s.tree(c, -0.82, 0.034, -0.32, 0.95)
    }

    private static func routeGas(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, IslePaint(0.60, 0.62, 0.67))
        let b = s.block(0.78, 0.36, 0.38, -0.52, 0.034, -0.24, c.main)
        s.face(b) { s.box(0.42, 0.20, 0.014, -0.12, 0.075, 0, c.accent, bevel: 0); s.box(0.39, 0.17, 0.018, -0.12, 0.09, 0, c.window, bevel: 0); for k in [Float(-0.18), -0.06] { s.box(0.008, 0.17, 0.022, k, 0.09, 0, c.accent, bevel: 0) }; s.door(c, 0.24, 0.13, 0.24, c.accent) }
        for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.02, 0.028, 0.016, 0, 0.318, 0, c.second, bevel: 0); s.box(b.width(side) + 0.02, 0.016, 0.014, 0, 0.288, 0, c.accent, bevel: 0) } }
        s.windows(b, c, cols: 2, w: 0.14, h: 0.12, base: 0.12, .plain, sides: [.back, .left, .right], frame: c.accent); s.parapet(b, c.main, floor: c.stone, h: 0.035)
        s.box(0.50, 0.13, 0.03, -0.52, b.top + 0.02, -0.10, c.second, bevel: 0.006); s.at(-0.52, b.top + 0.02, -0.084) { s.sign(0, 0.016, 0.42, 0.10, c.second, c.lit(c.white, day: 0.3), strokes: 5) }
        // 大棚
        s.box(0.92, 0.060, 0.56, 0.34, 0.50, -0.06, c.main, bevel: 0.016); s.box(0.93, 0.020, 0.57, 0.34, 0.520, -0.06, c.second, bevel: 0); for i in 0..<4 { s.box(0.10, 0.006, 0.06, 0.04 + Float(i) * 0.20, 0.496, -0.06, c.bulb, bevel: 0) }
        for x in [Float(0.08), 0.62] { s.cyl(0.026, 0.45, x, 0.05, -0.06, c.main, seg: 12); s.box(0.26, 0.022, 0.15, x, 0.034, -0.06, c.stone.shade(0.25), bevel: 0.006) }
        for x in [Float(0.01), 0.15, 0.55, 0.69] { s.box(0.070, 0.17, 0.060, x, 0.056, -0.06, c.second, bevel: 0.012); s.box(0.074, 0.05, 0.064, x, 0.150, -0.06, c.white, bevel: 0); s.ball(0.032, x, 0.256, -0.06, c.lit(c.gold.finished(.matte), day: 0.3), seg: 11); s.rod(V3(x + 0.036, 0.16, -0.05), V3(x + 0.050, 0.09, -0.04), 0.005, c.ink); s.rod(V3(x + 0.050, 0.09, -0.04), V3(x + 0.038, 0.20, -0.04), 0.005, c.ink) }
        // 敞篷車
        s.at(0.32, 0.034, 0.24) { let paint = c.accent
            for dx in [Float(-0.14), 0.14] { for side in [Float(-1), 1] { s.disc(0.048, 0.030, dx, 0.048, side > 0 ? 0.072 : -0.102, c.ink, seg: 14); s.disc(0.026, 0.035, dx, 0.048, side > 0 ? 0.072 : -0.107, c.white, seg: 12) } }
            s.box(0.50, 0.075, 0.185, 0, 0.040, 0, paint, bevel: 0.026); s.box(0.504, 0.012, 0.190, 0, 0.068, 0, c.steel, bevel: 0); s.box(0.20, 0.030, 0.145, -0.035, 0.105, 0, c.ink, bevel: 0); s.box(0.19, 0.05, 0.14, -0.03, 0.086, 0, c.cream, bevel: 0.01); s.box(0.03, 0.055, 0.14, -0.115, 0.115, 0, c.second, bevel: 0.01); s.at(0.075, 0.110, 0, roll: 0.35) { s.box(0.010, 0.062, 0.155, 0, 0, 0, c.steel, bevel: 0); s.box(0.012, 0.050, 0.140, 0, 0.005, 0, c.window, bevel: 0) }
            for side in [Float(-1), 1] { s.prism([(side * 0.080, 0.105), (side * 0.092, 0.105), (side * 0.088, 0.150)], from: -0.25, to: -0.15, paint); s.ball(0.016, 0.248, 0.085, side * 0.065, c.bulb, seg: 7) }; person(s, c, -0.03, 0.10, 0.035, c.second, 0.75, hat: c.gold.finished(.matte)) }
        // 高招牌、輪胎
        s.cyl(0.016, 0.90, 0.88, 0.034, -0.38, c.steel, seg: 8); s.at(0.86, 0.80, -0.38) { s.box(0.20, 0.20, 0.05, 0, 0, 0, c.second, bevel: 0.012); for y in [Float(0), .pi] { s.at(0, 0, 0, yaw: y) { s.star(0.070, 0, 0.115, 0.026, c.lit(c.accent.shade(0.6), day: 0.3), thick: 0.010); s.box(0.15, 0.024, 0.054, 0, 0.020, 0, c.white, bevel: 0) } } }
        for k in 0..<3 { s.ring(0.040, 0.016, -0.20, 0.050 + Float(k) * 0.030, 0.06, c.ink, flat: true, seg: 14) }; for i in 0..<5 { s.box(0.16, 0.004, 0.018, -0.78 + Float(i) * 0.38, 0.034, 0.44, c.white, bevel: 0) }; for (x, h) in [(Float(-0.86), Float(0.24)), (-0.76, 0.14)] { s.cyl(0.030, h, x, 0.034, 0.20, c.leaf, seg: 9); s.ball(0.030, x, 0.034 + h, 0.20, c.leaf, seg: 9) }; s.rod(V3(-0.86, 0.15, 0.20), V3(-0.93, 0.15, 0.20), 0.016, c.leaf); s.rod(V3(-0.93, 0.15, 0.20), V3(-0.93, 0.22, 0.20), 0.016, c.leaf); s.ball(0.016, -0.93, 0.22, 0.20, c.leaf, seg: 7)
        s.cyl(0.10, 0.012, -0.83, 0.034, 0.20, c.sand, seg: 14)
    }

    private static func seaPlane(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.water)
        for i in 0..<14 { s.box(0.14, 0.004, 0.016, -0.74 + IsleScenery.noise(i, 3) * 1.44, 0.035, -0.84 + Float(i) * 0.125, c.white, bevel: 0) }
        // 木棧橋
        s.box(0.26, 0.022, 1.20, -0.76, 0.095, 0.30, c.wood.shade(0.15), bevel: 0.003); for i in 0..<14 { s.box(0.262, 0.005, 0.008, -0.76, 0.117, -0.26 + Float(i) * 0.088, c.wood.shade(-0.2), bevel: 0) }; for z in [Float(-0.24), 0.16, 0.56, 0.84] { for x in [Float(-0.87), -0.65] { s.cyl(0.018, 0.15, x, 0.025, z, c.wood, seg: 7) } }
        let hut = s.block(0.20, 0.17, 0.22, -0.78, 0.117, 0.64, c.main); s.face(hut, .right) { s.door(c, 0.04, 0.07, 0.12, c.second, step: false); s.window(c, -0.055, 0.06, 0.06, 0.06) }; s.windows(hut, c, cols: 1, w: 0.07, h: 0.06, base: 0.06, sides: [.front, .back, .left]); s.gableRoof(hut, 0.10, c.second, wall: c.main, over: 0.035, alongZ: true, ribs: 5)
        // 飛機：機頭朝前方 +z
        s.at(0.16, 0.115, -0.02, yaw: -0.18) {
            for side in [Float(-1), 1] { s.rod(V3(side * 0.18, 0.0, -0.30), V3(side * 0.18, 0.0, 0.34), 0.050, c.second, seg: 12); s.ball(0.050, side * 0.18, 0, 0.34, c.second, sz: 2.0, seg: 12); s.ball(0.050, side * 0.18, 0, -0.30, c.second, sz: 2.2, seg: 12); for z in [Float(-0.16), 0.18] { s.rod(V3(side * 0.18, 0.03, z), V3(side * 0.06, 0.18, z), 0.010, c.steel); s.rod(V3(side * 0.18, 0.03, z), V3(side * 0.06, 0.18, -z * 0.4), 0.007, c.steel) } }
            s.rod(V3(0, 0.26, -0.16), V3(0, 0.26, 0.30), 0.105, c.main, seg: 20); s.ball(0.105, 0, 0.26, 0.30, c.main, sz: 0.5, seg: 20)
            s.at(0, 0.26, -0.16, pitch: -.pi / 2 - 0.06) { s.lathe([(0.105, 0), (0.088, 0.18), (0.055, 0.40), (0.028, 0.52), (0, 0.54)], 0, 0, 0, c.main, seg: 20) }
            s.ring(0.107, 0.008, 0, 0.26, 0.24, c.second, seg: 22)
            // 駕駛艙
            s.box(0.155, 0.095, 0.20, 0, 0.325, 0.10, c.main, bevel: 0.022); s.box(0.160, 0.055, 0.12, 0, 0.345, 0.10, c.window, bevel: 0); s.box(0.130, 0.060, 0.205, 0, 0.342, 0.10, c.window, bevel: 0); s.box(0.166, 0.060, 0.010, 0, 0.343, 0.10, c.main, bevel: 0)
            for side in [Float(-1), 1] { for z in [Float(-0.05), -0.15] { s.at(side * 0.100, 0.275, z, yaw: side * .pi / 2) { s.disc(0.024, 0.010, 0, 0, -0.002, c.second, seg: 12); s.disc(0.017, 0.013, 0, 0, -0.002, c.window, seg: 12) } } }
            // 機翼
            s.box(1.06, 0.030, 0.22, 0, 0.415, 0.08, c.main, bevel: 0.010); for side in [Float(-1), 1] { s.box(0.15, 0.034, 0.224, side * 0.455, 0.413, 0.08, c.second, bevel: 0.010); s.rod(V3(side * 0.34, 0.415, 0.08), V3(side * 0.095, 0.24, 0.08), 0.009, c.steel); s.box(0.05, 0.036, 0.226, side * 0.28, 0.412, 0.08, c.accent, bevel: 0) }
            s.box(0.40, 0.018, 0.12, 0, 0.315, -0.62, c.main, bevel: 0.006); s.prism([(-0.68, 0.30), (-0.50, 0.30), (-0.62, 0.52), (-0.69, 0.52)], from: -0.010, to: 0.010, c.second)
            s.at(0, 0.26, 0.352) { s.disc(0.060, 0.022, 0, 0, 0, c.steel, seg: 16) }
            s.moving(.spinZ(symmetry: 3), 0, 0.26, 0.392) { for i in 0..<3 { s.at(0, 0, 0, roll: Float(i) * 2.0944) { s.box(0.030, 0.155, 0.008, 0, 0.01, 0, c.ink, bevel: 0.003); s.box(0.030, 0.030, 0.010, 0, 0.135, 0, c.accent, bevel: 0) } }; s.ball(0.026, 0, 0, 0.004, c.second, sz: 1.4, seg: 10) }
        }
        // 浮標、棕櫚沙洲
        for (x, z) in [(Float(0.78), Float(0.76)), (-0.30, 0.82)] { s.cone(0.045, 0.030, 0.06, x, 0.034, z, c.second, seg: 10); s.cone(0.030, 0.012, 0.055, x, 0.094, z, c.white, seg: 10); s.ball(0.014, x, 0.158, z, c.bulb, seg: 6) }
        s.ball(0.24, 0.66, 0.030, -0.70, c.sand, sy: 0.24, from: 0.5, to: 1, seg: 18); IsleScenery.palm(s, 0.66, 0.06, -0.70, 0.72, lean: V3(-0.03, 0, 0.02)); person(s, c, -0.70, 0.117, 0.22, c.accent.finished(.matte), 1.1, hat: c.white); suitcase(s, c, -0.80, 0.117, 0.18, 0.09, 0.075, 0.045, c.second, yaw: 0.4); s.rod(V3(-0.64, 0.15, 0.10), V3(-0.08, 0.13, 0.20), 0.004, c.cream, seg: 4)
    }

    private static func controlTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(3)
        s.pad(.single, c.stone)
        let b = s.block(0.68, 0.24, 0.46, 0, 0.034, -0.10, c.main)
        s.face(b) { s.slidingDoor(c, 0, 0.18, 0.18, frame: c.accent); for x in [Float(-0.23), 0.23] { s.window(c, x, 0.08, 0.14, 0.09, .plain, frame: c.accent) } }; s.windows(b, c, cols: 2, w: 0.13, h: 0.09, base: 0.08, .plain, sides: [.right, .left, .back], frame: c.accent); s.parapet(b, c.accent, floor: c.slate, h: 0.03)
        s.lathe([(0.15, 0), (0.115, 0.14), (0.105, 0.50), (0.14, 0.64), (0.22, 0.72)], 0, b.top, -0.10, c.main, seg: 24); for y in [Float(0.20), 0.34, 0.48] { s.lathe([(0.1145, 0), (0.1125, 0.055)], 0, b.top + y, -0.10, c.second, seg: 24) }
        let y = b.top + 0.72
        s.cyl(0.245, 0.030, 0, y, -0.10, c.second, seg: 24); s.cone(0.185, 0.235, 0.16, 0, y + 0.03, -0.10, c.window, seg: 8); for i in 0..<8 { let a = Float(i) / 8 * 2 * .pi; s.rod(V3(cos(a) * 0.185, y + 0.03, -0.10 + sin(a) * 0.185), V3(cos(a) * 0.235, y + 0.19, -0.10 + sin(a) * 0.235), 0.010, c.white) }
        for i in 0..<16 { let a = Float(i) / 16 * 2 * .pi; s.cyl(0.004, 0.06, cos(a) * 0.235, y + 0.03, -0.10 + sin(a) * 0.235, c.steel, seg: 4) }; s.ring(0.235, 0.005, 0, y + 0.092, -0.10, c.steel, flat: true, seg: 28)
        s.cyl(0.265, 0.035, 0, y + 0.19, -0.10, c.main, seg: 24); s.cone(0.24, 0.09, 0.05, 0, y + 0.225, -0.10, c.accent, seg: 24); s.cyl(0.03, 0.05, 0, y + 0.275, -0.10, c.steel, seg: 10)
        s.moving(.spinY(symmetry: 1), 0, y + 0.325, -0.10) { s.box(0.20, 0.055, 0.016, 0, 0, 0.01, c.second, bevel: 0.006); s.box(0.03, 0.03, 0.03, 0, 0, -0.01, c.steel, bevel: 0) }
        s.cyl(0.005, 0.16, 0.13, y + 0.23, -0.16, c.iron, seg: 5); s.ball(0.014, 0.13, y + 0.40, -0.16, c.lit(c.second, day: 0.5), seg: 7)
        // 停機小飛機與風向袋
        s.at(0.18, 0.034, 0.30, yaw: 2.6) { s.rod(V3(-0.11, 0.055, 0), V3(0.10, 0.055, 0), 0.026, c.white, seg: 12); s.ball(0.026, 0.10, 0.055, 0, c.white, sx: 1.5, seg: 11); s.box(0.070, 0.008, 0.32, 0.0, 0.048, 0, c.white, bevel: 0); for k in [Float(-0.14), 0.14] { s.box(0.072, 0.009, 0.04, 0, 0.0475, k, c.accent, bevel: 0) }; s.box(0.036, 0.007, 0.13, -0.105, 0.062, 0, c.white, bevel: 0); s.prism([(-0.004, 0.06), (0.004, 0.06), (0.004, 0.125), (-0.004, 0.125)], from: -0.125, to: -0.090, c.second); s.box(0.03, 0.018, 0.034, 0.082, 0.066, 0, c.window, bevel: 0.004); for (x, k) in [(Float(0.075), Float(0)), (-0.01, -0.04), (-0.01, 0.04)] { s.cyl(0.005, 0.034, x, 0.004, k, c.steel, seg: 4); s.disc(0.012, 0.010, x, 0.012, k - 0.005, c.ink, seg: 8) } }
        s.cyl(0.008, 0.34, -0.36, 0.034, 0.30, c.steel, seg: 6); s.at(-0.36, 0.36, 0.30, yaw: -0.4, roll: -1.45) { for i in 0..<4 { s.cone(0.034 - Float(i) * 0.005, 0.029 - Float(i) * 0.005, 0.040, 0, Float(i) * 0.040, 0, i % 2 == 0 ? c.second : c.white, seg: 10) } }
        for i in 0..<4 { s.box(0.09, 0.004, 0.018, -0.20 + Float(i) * 0.14, 0.034, 0.44, c.gold.finished(.matte), bevel: 0) }
    }

    private static func oceanLiner(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.quad, c.deepWater)
        for i in 0..<20 { s.box(0.16, 0.004, 0.014, -1.76 + Float(i) * 0.185, 0.035, i % 2 == 0 ? 0.42 - Float(i % 3) * 0.03 : -0.42 + Float(i % 3) * 0.03, c.water.shade(0.35), bevel: 0) }
        // 船身
        func outline(_ k: Float, _ bow: Float) -> [(x: Float, z: Float)] { [(-1.72, -0.18), (-1.60, -0.27), (-0.6, -0.30), (0.7, -0.30), (1.28, -0.20), (1.60 + bow, -0.05), (1.66 + bow, 0), (1.60 + bow, 0.05), (1.28, 0.20), (0.7, 0.30), (-0.6, 0.30), (-1.60, 0.27), (-1.72, 0.18)].map { ($0.0, $0.1 * k) } }
        s.plate(outline(0.90, 0.02), 0.026, 0.075, c.accent, taper: 0.97); s.plate(outline(1.0, 0.16), 0.100, 0.215, c.main, taper: 0.965); s.plate(outline(1.012, 0.17), 0.313, 0.020, c.second); s.plate(outline(0.95, 0.14), 0.332, 0.006, c.wood.shade(0.35))
        for side in [Float(1), -1] { s.at(0, 0, side * 0.300, yaw: side > 0 ? 0 : .pi) { for r in 0..<2 { for i in 0..<14 { let x: Float = -0.72 + Float(i) * 0.10; if x > 0.62 { continue }; s.disc(0.014, 0.010, side * x, 0.175 + Float(r) * 0.065, -0.008, c.gold, seg: 9); s.disc(0.010, 0.013, side * x, 0.175 + Float(r) * 0.065, -0.008, c.window, seg: 9) } } } }
        // 甲板層
        let decks: [(Float, Float, Float, Float)] = [(2.42, 0.46, -0.16, 0.338), (2.12, 0.40, -0.18, 0.448), (1.70, 0.34, -0.14, 0.558)]
        for (k, d) in decks.enumerated() {
            let b = s.block(d.0, 0.095, d.1, d.2, d.3, 0, c.second, bevel: 0.008)
            for side in [IsleSide.front, .back] { s.face(b, side) { let n = Int(d.0 / 0.085); for i in 0..<n { s.box(0.048, 0.044, 0.008, d.0 * ((Float(i) + 0.5) / Float(n) - 0.5) * 0.97, 0.028, 0, c.window, bevel: 0) } } }
            for side in [IsleSide.left, .right] { s.face(b, side) { for i in 0..<4 { s.box(0.060, 0.046, 0.008, d.1 * ((Float(i) + 0.5) / 4 - 0.5) * 0.92, 0.030, 0, c.window, bevel: 0) } } }
            s.box(d.0 + 0.05, 0.014, d.1 + 0.05, d.2, d.3 + 0.095, 0, k == 2 ? c.wood.shade(0.35) : c.second.shade(-0.05), bevel: 0.003)
        }
        let roof: Float = 0.667
        // 駕駛台
        let bridge = s.block(0.22, 0.10, 0.42, 0.56, roof, 0, c.second, bevel: 0.010); s.face(bridge, .right) { s.box(0.38, 0.045, 0.010, 0, 0.040, 0, c.window, bevel: 0) }; for side in [IsleSide.front, .back] { s.face(bridge, side) { s.box(0.16, 0.045, 0.010, 0, 0.040, 0, c.window, bevel: 0) } }; s.box(0.25, 0.014, 0.45, 0.56, bridge.top, 0, c.second, bevel: 0.003); s.cyl(0.008, 0.26, 0.56, bridge.top, 0, c.gold, seg: 6); s.box(0.10, 0.012, 0.012, 0.56, bridge.top + 0.18, 0, c.gold, bevel: 0); s.ball(0.012, 0.56, bridge.top + 0.27, 0, c.bulb, seg: 6)
        // 三支煙囪
        for (i, x) in [Float(0.24), -0.18, -0.60].enumerated() { s.at(x, roof, 0, roll: 0.10) { s.cyl(0.085, 0.24, 0, 0, 0, c.accent, seg: 20); s.cyl(0.0865, 0.030, 0, 0.145, 0, c.second, seg: 20); s.cyl(0.088, 0.065, 0, 0.190, 0, c.ink, seg: 20); s.cyl(0.072, 0.006, 0, 0.252, 0, c.iron, seg: 18) }; if i < 2 { s.smoke(x - 0.03, roof + 0.34, 0) } }
        // 救生艇、泳池、前後甲板
        for side in [Float(-1), 1] { for i in 0..<6 { let x: Float = -0.82 + Float(i) * 0.24; s.at(x, 0.565, side * 0.235) { s.rod(V3(-0.055, 0, 0), V3(0.055, 0, 0), 0.026, c.accent.shade(0.2), seg: 9); s.ball(0.026, 0.055, 0, 0, c.accent.shade(0.2), sx: 1.5, seg: 9); s.ball(0.026, -0.055, 0, 0, c.accent.shade(0.2), sx: 1.5, seg: 9); s.box(0.13, 0.016, 0.040, 0, 0.014, 0, c.white, bevel: 0); for k in [Float(-0.04), 0.04] { s.rod(V3(k, 0, 0), V3(k, 0.045, -side * 0.045), 0.004, c.steel, seg: 4) } } } }
        s.box(0.22, 0.016, 0.20, -1.14, 0.557, 0, c.second, bevel: 0.003); s.box(0.19, 0.005, 0.17, -1.14, 0.571, 0, c.water, bevel: 0); for i in 0..<3 { s.parasol(-1.44, 0.43, -0.13 + Float(i) * 0.13, 0.055, 0.025, [c.accent, c.gold.finished(.matte), c.water][i], c.white); s.cyl(0.003, 0.10, -1.44, 0.338, -0.13 + Float(i) * 0.13, c.steel, seg: 4) }
        s.cyl(0.010, 0.42, 1.24, 0.338, 0, c.gold, seg: 6); s.rod(V3(1.24, 0.74, 0), V3(0.56, 1.00, 0), 0.0025, c.ink, seg: 3); s.rod(V3(1.24, 0.74, 0), V3(1.72, 0.36, 0), 0.0025, c.ink, seg: 3)
        for i in 1..<8 { let t = Float(i) / 8, p = V3(1.24 + 0.48 * t, 0.74 - 0.38 * t, 0), q = V3(1.24 + 0.48 * (t - 0.10), 0.74 - 0.38 * (t - 0.10), 0), tri = [p, q, (p + q) * 0.5 - V3(0.015, 0.060, 0)], tone = [c.accent, c.gold.finished(.matte), c.water, c.white][i % 4]; s.polygon(tri, tone); s.polygon(tri.reversed(), tone) }
        for x in [Float(1.00), 1.44] { s.box(0.07, 0.030, 0.07, x, 0.338, 0, c.second, bevel: 0.004); s.cyl(0.014, 0.022, x, 0.366, 0, c.iron, seg: 8) }; s.flag(-1.66, 0.338, 0, c.gold, c.accent, h: 0.22)
        s.ball(0.10, 1.74, 0.034, 0.10, c.white, sx: 1.4, sy: 0.10, seg: 12); s.ball(0.10, 1.74, 0.034, -0.10, c.white, sx: 1.4, sy: 0.10, seg: 12)
    }

    private static func jet(_ s: IsleSculptor, _ c: IslePalette, _ tail: IslePaint) {
        // 機頭朝 +x，原點在機身正下方地面
        let y: Float = 0.165, r: Float = 0.072
        s.rod(V3(-0.30, y, 0), V3(0.40, y, 0), r, c.main, seg: 20)
        s.at(0.40, y, 0, roll: -.pi / 2) { s.lathe([(r, 0), (0.066, 0.045), (0.048, 0.095), (0.022, 0.130), (0, 0.140)], 0, 0, 0, c.main, seg: 20) }
        s.at(-0.30, y, 0, roll: .pi / 2 - 0.10) { s.lathe([(r, 0), (0.058, 0.10), (0.030, 0.22), (0.010, 0.27)], 0, 0, 0, c.main, seg: 20) }
        for side in [Float(1), -1] { s.at(0.05, y + 0.012, 0, yaw: side > 0 ? 0 : .pi) { s.at(0, 0, r - 0.003) { for i in 0..<12 { s.box(0.018, 0.022, 0.006, -0.275 + Float(i) * 0.05, -0.006, 0, c.window, bevel: 0) }; s.box(0.66, 0.010, 0.005, 0, -0.030, 0, tail, bevel: 0) } } }
        s.at(0.455, y + 0.036, 0, roll: -0.62) { s.box(0.035, 0.018, 0.080, 0, -0.006, 0, c.ink, bevel: 0.004) }
        for side in [Float(-1), 1] {
            func wing(_ p: [(x: Float, z: Float)], _ h: Float, _ t: Float, _ paint: IslePaint) { s.plate(p.map { ($0.x, $0.z * side) }, h, t, paint) }
            wing([(0.14, 0.05), (-0.02, 0.05), (-0.18, 0.285), (-0.11, 0.285)], y - 0.040, 0.014, c.main.shade(-0.05)); wing([(-0.11, 0.285), (-0.18, 0.285), (-0.195, 0.315), (-0.145, 0.315)], y - 0.040, 0.050, tail)
            wing([(-0.40, 0.02), (-0.49, 0.02), (-0.555, 0.15), (-0.50, 0.15)], y + 0.022, 0.010, c.main.shade(-0.05))
            s.at(0.045, y - 0.070, side * 0.150, roll: .pi / 2) { s.cyl(0.032, 0.10, 0, -0.01, 0, tail, seg: 14); s.cyl(0.033, 0.012, 0, -0.022, 0, c.steel, seg: 14); s.cyl(0.024, 0.004, 0, -0.026, 0, c.ink, seg: 12) }; s.box(0.05, 0.030, 0.008, 0.005, y - 0.052, side * 0.150, c.main, bevel: 0)
            s.cyl(0.007, 0.10, -0.05, 0.034, side * 0.055, c.steel, seg: 5); s.disc(0.024, 0.018, -0.05, 0.030, side * 0.055 - 0.009, c.ink, seg: 11)
        }
        let f: [V3] = [V3(-0.36, y + 0.045, 0.007), V3(-0.53, y + 0.045, 0.007), V3(-0.585, y + 0.245, 0.007), V3(-0.515, y + 0.245, 0.007)], g = f.map { $0 - V3(0, 0, 0.014) }
        s.polygon(f.reversed(), tail); s.polygon(g, tail); for i in f.indices { let j = (i + 1) % f.count; s.polygon([f[i], f[j], g[j], g[i]], tail.shade(-0.1)) }
        s.cyl(0.006, 0.10, 0.36, 0.030, 0, c.steel, seg: 5); s.disc(0.018, 0.016, 0.36, 0.022, -0.008, c.ink, seg: 10)
    }

    private static func skyHarbor(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.quad, IslePaint(0.42, 0.45, 0.51))
        // 跑道標線
        s.box(3.92, 0.004, 0.40, 0, 0.034, 0.26, IslePaint(0.30, 0.32, 0.37), bevel: 0); for i in 0..<11 { s.box(0.18, 0.004, 0.020, -1.50 + Float(i) * 0.30, 0.038, 0.26, c.white, bevel: 0) }; for side in [Float(-1), 1] { for k in 0..<5 { s.box(0.16, 0.004, 0.030, side * 1.82, 0.038, 0.12 + Float(k) * 0.07, c.white, bevel: 0) } }; for i in 0..<16 { for z in [Float(0.07), 0.45] { s.ball(0.010, -1.84 + Float(i) * 0.245, 0.042, z, c.lit(i % 2 == 0 ? c.accent : c.second, day: 0.4), seg: 5) } }
        // 航廈：波浪屋頂玻璃大廳
        let hall = s.block(1.86, 0.26, 0.30, -0.62, 0.034, -0.31, c.main); for side in IsleSide.allCases { s.face(hall, side) { let w = hall.width(side), n = max(3, Int(w / 0.10)); s.box(w - 0.03, 0.185, 0.010, 0, 0.055, 0, c.window, bevel: 0); for i in 0...n { s.box(0.008, 0.185, 0.016, (w - 0.03) * (Float(i) / Float(n) - 0.5), 0.055, 0, c.white, bevel: 0) }; s.box(w, 0.012, 0.018, 0, 0.14, 0, c.white, bevel: 0) } }
        let n = 30
        for i in 0..<n { func h(_ k: Int) -> Float { let t = Float(k) / Float(n); return 0.325 + 0.055 * sin(t * .pi * 5) + 0.02 }; func x(_ k: Int) -> Float { -1.60 + 1.96 * Float(k) / Float(n) }
            let x0 = x(i), x1 = x(i + 1), a = h(i), b = h(i + 1), zf: Float = -0.115, zb: Float = -0.485, t: Float = 0.024
            s.polygon([V3(x0, a + t, zf), V3(x1, b + t, zf), V3(x1, b + t, zb), V3(x0, a + t, zb)], c.main); s.polygon([V3(x0, a, zb), V3(x1, b, zb), V3(x1, b, zf), V3(x0, a, zf)], c.main.shade(-0.2)); s.polygon([V3(x0, a, zf), V3(x1, b, zf), V3(x1, b + t, zf), V3(x0, a + t, zf)], c.second); s.polygon([V3(x1, b, zb), V3(x0, a, zb), V3(x0, a + t, zb), V3(x1, b + t, zb)], c.second)
            s.polygon([V3(x0, 0.290, -0.162), V3(x1, 0.290, -0.162), V3(x1, b, -0.162), V3(x0, a, -0.162)], c.window); s.polygon([V3(x1, 0.290, -0.458), V3(x0, 0.290, -0.458), V3(x0, a, -0.458), V3(x1, b, -0.458)], c.window)
            if i == 0 { s.polygon([V3(x0, a, zb), V3(x0, a, zf), V3(x0, a + t, zf), V3(x0, a + t, zb)], c.second) }; if i == n - 1 { s.polygon([V3(x1, b, zf), V3(x1, b, zb), V3(x1, b + t, zb), V3(x1, b + t, zf)], c.second) } }
        for x in [Float(-1.56), 0.32] { for z in [Float(-0.14), -0.46] { s.cyl(0.011, 0.31, x, 0.034, z, c.white, seg: 7) } }
        s.at(-0.62, 0.15, -0.155) { s.sign(0, 0, 0.50, 0.075, c.second, c.white, strokes: 6) }
        // 空橋
        for x in [Float(-1.12)] { s.box(0.085, 0.080, 0.16, x, 0.145, -0.085, c.main, bevel: 0.006); s.box(0.088, 0.035, 0.13, x, 0.168, -0.085, c.window, bevel: 0); s.cyl(0.012, 0.11, x, 0.036, -0.04, c.steel, seg: 7); s.box(0.11, 0.10, 0.06, x, 0.138, 0.005, c.second, bevel: 0.008) }
        // 塔台
        s.lathe([(0.095, 0), (0.062, 0.10), (0.056, 0.60), (0.080, 0.70), (0.13, 0.76)], 0.62, 0.034, -0.30, c.main, seg: 20); s.lathe([(0.0595, 0), (0.0585, 0.05)], 0.62, 0.46, -0.30, c.second, seg: 20); s.cone(0.105, 0.135, 0.095, 0.62, 0.79, -0.30, c.window, seg: 10); for i in 0..<10 { let a = Float(i) / 10 * 2 * .pi; s.rod(V3(0.62 + cos(a) * 0.105, 0.79, -0.30 + sin(a) * 0.105), V3(0.62 + cos(a) * 0.135, 0.885, -0.30 + sin(a) * 0.135), 0.006, c.white, seg: 4) }; s.cyl(0.150, 0.022, 0.62, 0.885, -0.30, c.main, seg: 20); s.cone(0.13, 0.05, 0.03, 0.62, 0.907, -0.30, c.second, seg: 20); s.cyl(0.005, 0.17, 0.62, 0.93, -0.30, c.iron, seg: 5); s.ball(0.014, 0.62, 1.11, -0.30, c.lit(c.vermilion, day: 0.5), seg: 7); s.beacon(0.62, 1.11, -0.30)
        // 機棚
        let hx: Float = 1.24, hz: Float = -0.27, hr: Float = 0.25, hw: Float = 0.40
        for i in 0..<12 { let a0 = Float(i) / 12 * .pi, a1 = Float(i + 1) / 12 * .pi, p = V3(hx + cos(a0) * hw * 0.72, 0.034 + sin(a0) * hr * 1.25, 0), q = V3(hx + cos(a1) * hw * 0.72, 0.034 + sin(a1) * hr * 1.25, 0), f = V3(0, 0, hz + 0.17), b = V3(0, 0, hz - 0.17); s.polygon([p + f, p + b, q + b, q + f], i % 2 == 0 ? c.stone.shade(0.15) : c.stone.shade(0.28)); s.polygon([V3(hx, 0.034, 0) + b, q + b, p + b], c.stone.shade(0.1)); s.polygon([V3(hx, 0.034, 0) + f, p + f, q + f], c.second.shade(-0.5)) }
        s.at(hx, 0.034, hz + 0.172) { for k in [Float(-0.115), 0.115] { s.box(0.19, 0.19, 0.010, k, 0, 0, c.white, bevel: 0); for j in 0..<3 { s.box(0.008, 0.19, 0.014, k - 0.05 + Float(j) * 0.05, 0, 0, c.stone, bevel: 0) } }; s.disc(0.045, 0.012, 0, 0.250, 0, c.accent, seg: 16) }
        // 飛機：一架滑行、一架停在空橋、一架剛起飛
        s.at(-1.02, 0, 0.17) { jet(s, c, c.second) }
        s.moving(.bob(height: 0.025), 0.60, 0.16, 0.17) { s.at(0, 0, 0, roll: 0.20) { jet(s, c, IslePaint(0.90, 0.34, 0.30)) } }
        // 地勤車、油車、風向袋
        for (i, p) in [(Float(-0.26), Float(-0.02)), (-0.15, -0.02), (-0.04, -0.02)].enumerated() { s.box(0.085, 0.022, 0.065, p.0, 0.050, p.1, c.iron, bevel: 0); for k in 0..<2 { s.box(0.036, 0.036, 0.050, p.0 - 0.020 + Float(k) * 0.040, 0.072, p.1, [c.vermilion, c.second, c.accent, c.leaf][(i + k) % 4], bevel: 0.004) }; for dz in [Float(-0.030), 0.030] { s.disc(0.013, 0.008, p.0, 0.047, p.1 + dz - 0.004, c.ink, seg: 8) } }; s.box(0.075, 0.055, 0.065, 0.075, 0.046, -0.02, c.accent, bevel: 0.008); s.box(0.03, 0.030, 0.067, 0.085, 0.066, -0.02, c.window, bevel: 0); for dz in [Float(-0.030), 0.030] { s.disc(0.016, 0.010, 0.075, 0.050, -0.02 + dz - 0.005, c.ink, seg: 8) }
        s.cyl(0.007, 0.26, 1.72, 0.034, -0.30, c.steel, seg: 6); s.at(1.72, 0.28, -0.30, yaw: -0.3, roll: -1.4) { for i in 0..<4 { s.cone(0.030 - Float(i) * 0.004, 0.026 - Float(i) * 0.004, 0.036, 0, Float(i) * 0.036, 0, i % 2 == 0 ? c.vermilion : c.white, seg: 9) } }
        s.tree(c, -1.82, 0.034, -0.34, 0.7); s.tree(c, 0.90, 0.034, -0.40, 0.55); s.tree(c, 1.86, 0.034, -0.40, 0.6)
    }
}
