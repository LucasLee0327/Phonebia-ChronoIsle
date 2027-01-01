import Foundation

/// 江南煙雨：白牆、黛瓦、石橋與撐著傘的人。
extension IsleSeriesArt {
    static let jiangnan: [IsleSeriesArt] = [
        IsleSeriesArt(.jiangnan, "awning_boat", "烏篷船", .ed1Common, .single, "#3A3F47", "#8A5A34", "#D1462F", "槳一落，月亮就碎成一河", awningBoat),
        IsleSeriesArt(.jiangnan, "stone_arch", "月洞石橋", .ed1Common, .single, "#B9BDB8", "#6FA8A0", "#7FB069", "橋和倒影，合起來是一輪滿月", stoneArch),
        IsleSeriesArt(.jiangnan, "river_teahouse", "臨水茶樓", .ed1Common, .single, "#F5F1E8", "#434A54", "#8C4A32", "一壺龍井，坐到雨停", riverTeahouse),
        IsleSeriesArt(.jiangnan, "umbrella_maker", "油紙傘鋪", .ed1Common, .single, "#F5F1E8", "#434A54", "#D9603B", "八十四道工序，只為擋一場雨", umbrellaMaker),
        IsleSeriesArt(.jiangnan, "plum_court", "梅花小院", .ed1Common, .single, "#F5F1E8", "#434A54", "#E27D94", "牆角那枝，開得比誰都早", plumCourt),
        IsleSeriesArt(.jiangnan, "lotus_gallery", "荷塘迴廊", .ed2Craft, .corner, "#9C3F33", "#434A54", "#E58FA8", "九曲迴廊，走慢一點才算走過", lotusGallery),
        IsleSeriesArt(.jiangnan, "dye_yard", "藍染坊", .ed2Craft, .duo, "#F5F1E8", "#2F5788", "#8A5A34", "風一吹，整個院子都是海", dyeYard),
        IsleSeriesArt(.jiangnan, "opera_stage", "水上戲臺", .ed2Craft, .single, "#B23B32", "#3E4651", "#E2B24A", "鑼鼓一響，船都靠了過來", operaStage),
        IsleSeriesArt(.jiangnan, "moon_gate", "月洞門花窗", .ed2Craft, .single, "#F8F5EE", "#434A54", "#7FB069", "框住的那一小塊，才是風景", moonGate),
        IsleSeriesArt(.jiangnan, "canal_row", "枕水人家", .ed3Landmark, .trio, "#F5F1E8", "#3E4651", "#8C4A32", "推開後窗，就是河", canalRow),
        IsleSeriesArt(.jiangnan, "mist_pagoda", "煙雨古塔", .ed3Landmark, .single, "#B5573F", "#3E4651", "#E2B24A", "塔鈴響了，雨就要來", mistPagoda),
        IsleSeriesArt(.jiangnan, "cloud_garden", "雲水園林", .ed4Wonder, .square, "#F5F1E8", "#3E4651", "#9C3F33", "一座園子，裝得下四季和一輩子", cloudGarden),
    ]

    private static let jade = IslePaint(0.44, 0.67, 0.64, finish: .gloss)

    private static func walker(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ robe: IslePaint, _ k: Float = 1, umbrella: IslePaint? = nil) {
        s.at(x, y, z) { s.cone(0.037 * k, 0.022 * k, 0.095 * k, 0, 0, 0, robe, seg: 10); s.ball(0.025 * k, 0, 0.115 * k, 0, IslePaint(0.99, 0.87, 0.76), seg: 9); s.ball(0.027 * k, 0, 0.122 * k, -0.005 * k, c.ink, sy: 0.85, seg: 9); s.ball(0.012 * k, 0, 0.148 * k, -0.010 * k, c.ink, seg: 7)
            if let p = umbrella { s.cyl(0.003, 0.15 * k, 0.026 * k, 0.055 * k, 0.012 * k, c.wood, seg: 4); oilUmbrella(s, 0.026 * k, 0.185 * k, 0.012 * k, 0.085 * k, p, c) } }
    }

    /// 撐開的油紙傘，y 是傘緣高度。
    private static func oilUmbrella(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ r: Float, _ p: IslePaint, _ c: IslePalette) {
        s.cone(r, 0.004, r * 0.42, x, y, z, p, seg: 16); s.cone(r * 0.56, 0.004, r * 0.245, x, y + r * 0.187, z, p.shade(0.22), seg: 16); s.cyl(0.006, r * 0.14, x, y + r * 0.40, z, c.wood, seg: 6)
    }

    /// 徽派白牆、黛瓦與馬頭牆。
    private static func house(_ s: IsleSculptor, _ c: IslePalette, _ w: Float, _ h: Float, _ d: Float, _ x: Float, _ y: Float, _ z: Float, wall: IslePaint, tile: IslePaint, rise: Float = 0.13, steps: Bool = true) -> IsleBlock {
        let b = s.block(w, h, d, x, y, z, wall, bevel: 0.006); s.gableRoof(b, rise, tile, wall: wall, over: 0.035, ribs: max(5, Int(w / 0.07)))
        for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.008, 0.035, 0.008, 0, 0, 0, c.stone.shade(-0.1), bevel: 0) } }
        if steps { for k in [Float(-1), 1] { let px = x + k * (w / 2 - 0.004); for (hw, top) in [(d / 2 + 0.030, Float(0.055)), (d * 0.34, rise * 0.62 + 0.035), (d * 0.16, rise + 0.060)] { s.box(0.034, top + 0.02, hw * 2, px, y + h - 0.02, z, wall, bevel: 0); s.box(0.060, 0.016, hw * 2 + 0.030, px, y + h + top, z, tile, bevel: 0.002) } } }
        return b
    }

    private static func lattice(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ w: Float, _ h: Float, _ wood: IslePaint) {
        s.box(w, h, 0.010, x, y, 0, wood, bevel: 0); s.box(w - 0.018, h - 0.018, 0.013, x, y + 0.009, 0, c.paper, bevel: 0); let n = max(2, Int(w / 0.030)), m = max(2, Int(h / 0.035)); for i in 1..<n { s.box(0.004, h - 0.018, 0.018, x + w * (Float(i) / Float(n) - 0.5), y + 0.009, 0, wood, bevel: 0) }; for j in 1..<m { s.box(w - 0.018, 0.004, 0.0175, x, y + h * Float(j) / Float(m), 0, wood, bevel: 0) }
    }

    private static func willow(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let bark = IslePaint(0.46, 0.36, 0.28), leaf = IslePaint(0.56, 0.74, 0.40)
        s.rod(V3(x, y, z), V3(x + 0.02 * k, y + 0.24 * k, z), 0.026 * k, bark, seg: 8); s.rod(V3(x + 0.02 * k, y + 0.24 * k, z), V3(x + 0.05 * k, y + 0.38 * k, z), 0.018 * k, bark, seg: 7)
        s.ball(0.11 * k, x + 0.04 * k, y + 0.43 * k, z, leaf, sy: 0.72, seg: 12)
        for i in 0..<13 {
            let a: Float = Float(i) / 13 * 2 * Float.pi
            let r: Float = (0.095 + 0.030 * IsleScenery.noise(i, 4)) * k
            let l: Float = (0.20 + 0.12 * IsleScenery.noise(i, 7)) * k
            let px: Float = x + 0.04 * k + cos(a) * r, pz: Float = z + sin(a) * r, top: Float = y + 0.42 * k
            let tint: Float = Float(i % 3) * 0.07
            s.ball(0.034 * k, px, top, pz, leaf.shade(tint), seg: 7)
            s.cone(0.006 * k, 0.026 * k, l, px + cos(a) * 0.012, top - l, pz + sin(a) * 0.012, leaf.shade(tint - 0.06), seg: 6)
        }
    }

    private static func plum(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ bloom: IslePaint) {
        let bark = IslePaint(0.36, 0.28, 0.26), p = V3(x, y, z)
        let a = p + V3(0.03, 0.13, 0) * k, b = a + V3(-0.07, 0.12, 0.02) * k, d = a + V3(0.09, 0.10, 0.01) * k, e = b + V3(0.05, 0.12, 0) * k, f = b + V3(-0.08, 0.06, 0.03) * k, g = d + V3(0.07, 0.03, 0.03) * k
        for (u, v, r) in [(p, a, Float(0.024)), (a, b, 0.018), (a, d, 0.015), (b, e, 0.010), (b, f, 0.009), (d, g, 0.008)] { s.rod(u, v, r * k, bark, seg: 7) }
        let buds: [V3] = [b, d, e, f, g, (b + e) * 0.5, (b + f) * 0.5, (d + g) * 0.5, (a + d) * 0.5]
        for (i, q) in buds.enumerated() {
            for j in 0..<4 {
                let t: Float = Float(i * 4 + j) * 2.4, lift: Float = 0.010 * k + Float(j % 2) * 0.014 * k
                let r: Float = (0.019 + 0.009 * IsleScenery.noise(i, j)) * k
                let dx: Float = cos(t) * 0.026 * k, dz: Float = sin(t) * 0.026 * k
                s.ball(r, q.x + dx, q.y + lift, q.z + dz, j == 3 ? bloom.shade(0.4) : bloom, seg: 7)
            }
        }
    }

    private static func lotus(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ bloom: IslePaint?) {
        let pad = IslePaint(0.38, 0.62, 0.42)
        for (dx, dz, r) in [(Float(0), Float(0), Float(0.046)), (0.070, 0.030, 0.034), (-0.045, 0.058, 0.030)] { s.cyl(r * k, 0.005, x + dx * k, y, z + dz * k, pad.shade(r * 4 - 0.15), seg: 12) }
        if let p = bloom { s.cyl(0.004 * k, 0.055 * k, x, y, z, pad, seg: 4); for ring in 0..<2 { for i in 0..<6 { let a = (Float(i) + Float(ring) * 0.5) * .pi / 3, r: Float = ring == 0 ? 0.020 : 0.010; s.at(x + cos(a) * r * k, y + 0.060 * k, z + sin(a) * r * k, yaw: -a, roll: ring == 0 ? -0.5 : -0.2) { s.ball(0.011 * k, 0, 0.008 * k, 0, p.shade(ring == 0 ? 0 : 0.3), sy: 2.0, seg: 6) } } } }
    }

    private static func taihu(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let rock = IslePaint(0.70, 0.73, 0.74)
        for (dx, dy, dz, r, h, t) in [(Float(0), Float(0), Float(0), Float(0.065), Float(0.24), Float(0)), (0.055, 0, 0.02, 0.046, 0.15, -0.08), (-0.055, 0, 0.01, 0.042, 0.18, 0.06), (0.02, 0.20, 0, 0.044, 0.10, 0.10)] { s.at(x + dx * k, y + dy * k, z + dz * k, yaw: dx * 20) { s.cone(r * k, r * 0.55 * k, h * k, 0, 0, 0, rock.shade(t), seg: 7); s.ball(r * 0.62 * k, 0, h * k, 0, rock.shade(t + 0.08), seg: 7) } }
        for (dx, dy) in [(Float(0.01), Float(0.11)), (-0.045, 0.08), (0.055, 0.07)] { s.at(x + dx * k, y + dy * k, z + 0.055 * k) { s.ball(0.017 * k, 0, 0, 0, rock.shade(-0.45), sz: 0.35, seg: 8) } }
    }

    private static func awningBoat(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, jade); for i in 0..<8 { s.box(0.10, 0.004, 0.010, -0.34 + IsleScenery.noise(i, 2) * 0.68, 0.035, -0.40 + Float(i) * 0.110, jade.shade(0.3), bevel: 0) }
        s.at(0.0, 0.034, 0.02, yaw: 0.28) { s.hull(0.80, 0.23, 0.085, c.second, deck: c.second.shade(0.3), stern: 0.42, stripe: c.main)
            for k in 0..<3 { let x: Float = -0.20 + Float(k) * 0.145; s.at(x, 0.085, 0) { let n = 9, r: Float = 0.112, l: Float = 0.150; for i in 0..<n { let a0 = Float(i) / Float(n) * .pi, a1 = Float(i + 1) / Float(n) * .pi, p = V3(-l / 2, sin(a0) * r * 1.15, cos(a0) * r), q = V3(-l / 2, sin(a1) * r * 1.15, cos(a1) * r), d = V3(l, 0, 0), tone = c.main.shade(Float(i % 2) * 0.10 + Float(k % 2) * 0.05); s.polygon([p, p + d, q + d, q], tone); s.polygon([q, q + d, p + d, p], c.wood.shade(0.1)) }; for e in [-l / 2, l / 2] { for i in 0..<n { let a0 = Float(i) / Float(n) * .pi, a1 = Float(i + 1) / Float(n) * .pi; s.rod(V3(e, sin(a0) * r * 1.16, cos(a0) * r * 1.01), V3(e, sin(a1) * r * 1.16, cos(a1) * r * 1.01), 0.006, c.wood.shade(0.15), seg: 4) } } } }
            s.box(0.08, 0.035, 0.06, -0.06, 0.082, 0, c.wood.shade(0.2), bevel: 0.004); s.cone(0.014, 0.010, 0.022, -0.06, 0.117, 0, c.white, seg: 8)
            s.at(-0.325, 0.082, 0) { walker(s, c, 0, 0, 0, c.water.shade(-0.3), 1.15); s.cone(0.050, 0.003, 0.034, 0, 0.140, -0.004, IslePaint(0.86, 0.72, 0.46), seg: 12) }; s.rod(V3(-0.26, 0.26, 0.06), V3(-0.40, 0.00, 0.20), 0.006, c.wood); s.box(0.030, 0.004, 0.06, -0.40, 0.002, 0.20, c.wood, bevel: 0); s.cyl(0.005, 0.12, 0.27, 0.085, 0, c.wood, seg: 5); s.chochin(c, 0.27, 0.235, 0, 0.032, c.accent) }
        for (x, z, b) in [(Float(-0.30), Float(-0.34), c.pink as IslePaint?), (0.32, 0.36, c.pink), (0.33, -0.24, nil), (-0.32, 0.36, nil)] { lotus(s, x, 0.036, z, 1.1, b) }; for k in 0..<6 { s.rod(V3(0.40 - Float(k) * 0.018, 0.034, -0.40), V3(0.40 - Float(k) * 0.024, 0.16 + Float(k % 3) * 0.04, -0.40 + Float(k % 2) * 0.02), 0.004, c.leaf, seg: 4) }
    }

    private static func stoneArch(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, jade); for (x, w) in [(Float(-0.43), Float(0.12)), (0.43, 0.12)] { s.box(w, 0.035, 0.96, x, 0.032, 0, c.grass, bevel: 0.004); s.box(0.020, 0.045, 0.96, x - (x > 0 ? 1 : -1) * w / 2, 0.030, 0, c.stone, bevel: 0) }
        // 半圓拱＋兩側石階
        let half: Float = 0.43, r: Float = 0.215, rise: Float = 0.33, d: Float = 0.25, n = 22
        func top(_ x: Float) -> Float { 0.060 + rise * (0.5 + 0.5 * cos(min(1, abs(x) / half) * .pi)) }
        func under(_ x: Float) -> Float { abs(x) < r ? 0.036 + (r * r - x * x).squareRoot() * 1.06 : 0.030 }
        for i in 0..<n { let x0 = -half + 2 * half * Float(i) / Float(n), x1 = x0 + 2 * half / Float(n), t0 = top(x0), t1 = top(x1), b0 = min(under(x0), t0 - 0.02), b1 = min(under(x1), t1 - 0.02), f = V3(0, 0, d / 2), tone = c.main.shade((IsleScenery.noise(i, 1) - 0.5) * 0.12)
            s.polygon([V3(x0, b0, 0) + f, V3(x1, b1, 0) + f, V3(x1, t1, 0) + f, V3(x0, t0, 0) + f], tone); s.polygon([V3(x1, b1, 0) - f, V3(x0, b0, 0) - f, V3(x0, t0, 0) - f, V3(x1, t1, 0) - f], tone); s.polygon([V3(x1, b1, 0) + f, V3(x0, b0, 0) + f, V3(x0, b0, 0) - f, V3(x1, b1, 0) - f], c.main.shade(-0.2))
            let st = max(t0, t1); s.box(x1 - x0, 0.030, d, (x0 + x1) / 2, st - 0.022, 0, c.main.shade(i % 2 == 0 ? 0.16 : 0.08), bevel: 0) }
        for i in 0..<11 { let a0 = Float(i) / 11 * .pi, a1 = Float(i + 1) / 11 * .pi; for z in [d / 2 + 0.004, -d / 2 - 0.004] { s.rod(V3(cos(a0) * r, 0.036 + sin(a0) * r * 1.06, z), V3(cos(a1) * r, 0.036 + sin(a1) * r * 1.06, z), 0.013, c.main.shade(i % 2 == 0 ? 0.22 : 0.05), seg: 4) } }
        for z in [-d / 2 + 0.012, d / 2 - 0.012] { let m = 8; for i in 0...m { let x = -half * 0.96 + 2 * half * 0.96 * Float(i) / Float(m), y = top(x); s.box(0.024, 0.085, 0.024, x, y, z, c.main.shade(0.2), bevel: 0.003); s.ball(0.014, x, y + 0.095, z, c.main.shade(0.3), seg: 7); if i < m { let x1 = -half * 0.96 + 2 * half * 0.96 * Float(i + 1) / Float(m), y1 = top(x1); s.rod(V3(x, y + 0.062, z), V3(x1, y1 + 0.062, z), 0.008, c.main.shade(0.25), seg: 4); s.rod(V3(x, y + 0.030, z), V3(x1, y1 + 0.030, z), 0.007, c.main.shade(0.15), seg: 4) } } }
        walker(s, c, 0.02, top(0) + 0.008, 0.0, c.pink, 1.05, umbrella: c.vermilion); walker(s, c, -0.20, top(-0.20) + 0.012, 0.02, c.water.shade(-0.2), 1.0)
        willow(s, -0.39, 0.060, -0.32, 0.95); s.bush(c, 0.42, 0.066, 0.34, 0.045, flower: c.pink); s.bush(c, 0.41, 0.066, -0.34, 0.050); lotus(s, 0.16, 0.036, 0.36, 1.1, c.pink); lotus(s, -0.18, 0.036, 0.30, 0.9, nil); lotus(s, 0.12, 0.036, -0.34, 1.0, c.pink); s.moving(.bob(height: 0.008), -0.06, 0.034, 0.22) { s.ball(0.026, 0, 0.018, 0, c.white, sx: 1.5, seg: 9); s.ball(0.016, 0.036, 0.046, 0, c.white, seg: 8); s.ball(0.008, 0.054, 0.043, 0, c.accent.mixed(c.gold), seg: 5) }
    }

    private static func riverTeahouse(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, jade); s.box(0.96, 0.050, 0.52, 0, 0.030, -0.21, c.stone.shade(0.05), bevel: 0.004)
        let y: Float = 0.080, a = s.block(0.70, 0.25, 0.38, 0, y, -0.20, c.main, bevel: 0.004); s.face(a) { for k in 0..<4 { lattice(s, c, -0.255 + Float(k) * 0.170, 0.012, 0.155, 0.20, c.accent) } }; for side in [IsleSide.left, .right, .back] { s.face(a, side) { let n = side == .back ? 3 : 2; for k in 0..<n { lattice(s, c, (Float(k) - Float(n - 1) / 2) * 0.17, 0.07, 0.11, 0.12, c.accent) } } }
        s.curvedRoof(0.88, 0.58, 0.085, 0, a.top, -0.18, c.second, lift: 0.045, ornament: false); let b = s.block(0.58, 0.19, 0.30, 0, a.top + 0.045, -0.20, c.main, bevel: 0.004)
        for side in IsleSide.allCases { s.face(b, side) { let w = b.width(side), n = max(2, Int(w / 0.14)); for k in 0..<n { lattice(s, c, w * ((Float(k) + 0.5) / Float(n) - 0.5), 0.055, w / Float(n) - 0.022, 0.115, c.accent) } } }; s.curvedRoof(0.82, 0.56, 0.20, 0, b.top - 0.004, -0.20, c.second, lift: 0.075)
        // 臨水平台
        s.box(0.66, 0.018, 0.24, 0, 0.088, 0.14, c.wood, bevel: 0.002); for (x, z) in [(Float(-0.30), Float(0.23)), (0, 0.23), (0.30, 0.23)] { s.cyl(0.013, 0.08, x, 0.020, z, c.wood.shade(-0.2), seg: 6) }; s.fence(V3(-0.32, 0.106, 0.25), V3(0.32, 0.106, 0.25), 7, c.accent, h: 0.062); for x in [Float(-0.17), 0.14] { s.table(c, x, 0.106, 0.15, c.wood.shade(0.2), r: 0.036); s.cone(0.012, 0.008, 0.018, x, 0.180, 0.15, c.white, seg: 7) }; walker(s, c, -0.07, 0.106, 0.16, IslePaint(0.44, 0.58, 0.48), 0.9); walker(s, c, 0.24, 0.106, 0.14, c.pink, 0.9)
        for x in [Float(-0.36), 0.36] { s.chochin(c, x, 0.250, 0.04, 0.030, c.vermilion); s.cyl(0.002, 0.06, x, 0.28, 0.04, c.ink, seg: 3) }; s.banner(0.42, 0.080, 0.0, c.gold.finished(.matte), c.ink, h: 0.32)
        willow(s, -0.40, 0.080, -0.34, 0.8); lotus(s, -0.30, 0.036, 0.37, 1.1, c.pink); lotus(s, 0.28, 0.036, 0.36, 1.1, c.pink); lotus(s, 0.02, 0.036, 0.38, 0.9, nil)
    }

    private static func umbrellaMaker(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.1)); let b = house(s, c, 0.70, 0.36, 0.34, 0, 0.034, -0.26, wall: c.main, tile: c.second)
        s.face(b) { s.box(0.56, 0.24, 0.010, 0, 0.0, 0, c.ink.mixed(c.wood), bevel: 0); s.box(0.60, 0.022, 0.030, 0, 0.235, 0, c.wood, bevel: 0); for x in [Float(-0.29), 0.29] { s.box(0.022, 0.235, 0.022, x, 0, 0, c.wood, bevel: 0) }; for (i, p) in [c.accent, c.gold.finished(.matte), jade, c.pink].enumerated() { s.at(-0.20 + Float(i) * 0.135, 0.135, 0.012, pitch: 1.35) { s.cone(0.056, 0.003, 0.020, 0, 0, 0, p, seg: 14); s.cone(0.030, 0.003, 0.0115, 0, 0.0092, 0, p.shade(0.25), seg: 14) } }; s.sign(0, 0.275, 0.32, 0.060, c.wood.shade(-0.2), c.gold, strokes: 4) }
        s.windows(b, c, cols: 2, w: 0.09, h: 0.10, base: 0.16, .cross, sides: [.back, .left, .right], frame: c.wood)
        // 懸在半空的一排傘（掛在繩上）
        for x in [Float(-0.42), 0.42] { s.cyl(0.011, 0.62, x, 0.034, 0.16, c.wood, seg: 7) }; s.rod(V3(-0.42, 0.64, 0.16), V3(0.42, 0.64, 0.16), 0.007, c.wood); for (i, p) in [c.pink, c.gold.finished(.matte), c.accent, jade, IslePaint(0.60, 0.50, 0.74)].enumerated() { let x: Float = -0.32 + Float(i) * 0.16, y: Float = 0.50 - Float(i % 2) * 0.045; s.cyl(0.0025, 0.64 - y - 0.03, x, y + 0.035, 0.16, c.ink, seg: 3); oilUmbrella(s, x, y, 0.16, 0.080, p, c); s.cyl(0.004, 0.085, x, y - 0.065, 0.16, c.wood, seg: 4) }
        // 地上晾傘
        for (x, z, p, r) in [(Float(-0.24), Float(0.26), c.accent, Float(0.125)), (0.05, 0.34, c.gold.finished(.matte), 0.105), (0.29, 0.24, jade, 0.115)] { s.at(x, 0.034, z, yaw: x * 2, pitch: 0.50) { s.at(0, 0.055, 0) { s.cone(r, 0.004, r * 0.40, 0, 0, 0, p, seg: 18); s.cone(r, 0.004, r * 0.36, 0, 0, 0, p.shade(-0.2), seg: 18); s.cone(r * 0.62, 0.004, r * 0.258, 0, r * 0.154, 0, p.shade(0.2), seg: 18); s.cyl(0.007, 0.02, 0, r * 0.38, 0, c.wood, seg: 6) } } }
        walker(s, c, 0.16, 0.034, 0.06, c.water.shade(-0.25), 1.15); s.box(0.14, 0.05, 0.09, -0.08, 0.034, 0.06, c.wood, bevel: 0.004); for i in 0..<5 { s.rod(V3(-0.13 + Float(i) * 0.024, 0.090, 0.03), V3(-0.12 + Float(i) * 0.024, 0.090, 0.09), 0.005, IslePaint(0.80, 0.74, 0.44), seg: 4) }; s.bamboo(-0.38, 0.034, -0.01, 0.36); s.pot(c, 0.42, 0.034, -0.02, 1.3, c.pink)
    }

    private static func plumCourt(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass); s.box(0.80, 0.008, 0.50, 0, 0.032, 0.16, c.stone.shade(0.12), bevel: 0)
        let b = house(s, c, 0.50, 0.27, 0.30, -0.16, 0.034, -0.27, wall: c.main, tile: c.second); s.face(b) { s.door(c, 0.0, 0.12, 0.19, c.wood); lattice(s, c, -0.155, 0.09, 0.10, 0.11, c.wood); lattice(s, c, 0.155, 0.09, 0.10, 0.11, c.wood) }; s.windows(b, c, cols: 1, w: 0.09, h: 0.09, base: 0.12, .round, sides: [.back, .left, .right], frame: c.wood)
        // 圍牆
        for (x, z, w, d) in [(Float(0.27), Float(-0.41), Float(0.36), Float(0.040)), (0.435, 0.0, 0.040, 0.86), (-0.435, 0.16, 0.040, 0.54)] { s.box(w, 0.20, d, x, 0.034, z, c.main, bevel: 0); s.box(w + (w > d ? 0 : 0.045), 0.020, d + (w > d ? 0.045 : 0), x, 0.234, z, c.second, bevel: 0.003); s.box(w + (w > d ? 0 : 0.018), 0.018, d + (w > d ? 0.018 : 0), x, 0.254, z, c.second.shade(0.12), bevel: 0.003) }
        for (x, w) in [(Float(-0.30), Float(0.30)), (0.30, 0.30)] { s.box(w, 0.10, 0.035, x, 0.034, 0.42, c.main, bevel: 0); s.box(w, 0.018, 0.062, x, 0.134, 0.42, c.second, bevel: 0.003) }; for x in [Float(-0.14), 0.14] { s.box(0.040, 0.24, 0.045, x, 0.034, 0.42, c.main, bevel: 0) }; s.curvedRoof(0.44, 0.15, 0.070, 0, 0.27, 0.41, c.second, lift: 0.030, ornament: false); s.chochin(c, 0, 0.225, 0.42, 0.024, c.vermilion)
        s.at(0.414, 0.155, 0.12, yaw: -.pi / 2) { s.disc(0.055, 0.008, 0, 0, 0, c.second, seg: 18); s.disc(0.044, 0.011, 0, 0, 0, c.grass.shade(-0.1), seg: 18) }; s.at(0.456, 0.155, 0.12, yaw: .pi / 2) { s.disc(0.055, 0.008, 0, 0, 0, c.second, seg: 18); s.disc(0.044, 0.011, 0, 0, 0, c.grass.shade(-0.1), seg: 18) }
        plum(s, c, 0.15, 0.034, -0.08, 1.45, c.accent); plum(s, c, -0.33, 0.034, 0.22, 0.82, c.white.shade(-0.02).mixed(c.pink)); for i in 0..<14 { s.ball(0.008, -0.16 + IsleScenery.noise(i, 1) * 0.54, 0.042, -0.06 + IsleScenery.noise(i, 5) * 0.40, c.accent.shade(Float(i % 3) * 0.15), sy: 0.3, seg: 5) }
        s.table(c, 0.04, 0.040, 0.16, c.stone, r: 0.050); s.box(0.060, 0.006, 0.060, 0.04, 0.115, 0.16, c.wood.shade(0.3), bevel: 0); walker(s, c, -0.10, 0.040, 0.18, c.white, 1.0); s.roundPond(0.060, 0.30, 0.036, 0.28, rim: c.stone, water: jade, h: 0.05); s.ball(0.012, 0.30, 0.093, 0.28, c.vermilion, sx: 1.6, sy: 0.4, seg: 6)
    }

    private static func lotusGallery(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.corner, jade)
        // 迴廊：沿著 L 形
        func gallery(_ a: V3, _ b: V3, _ n: Int) { let alongX = abs(b.x - a.x) > abs(b.z - a.z), len = alongX ? abs(b.x - a.x) : abs(b.z - a.z), m = (a + b) * 0.5
            s.box(alongX ? len : 0.25, 0.030, alongX ? 0.25 : len, m.x, 0.085, m.z, c.wood.shade(0.15), bevel: 0.003)
            for i in 0...n { let t = Float(i) / Float(n), p = a + (b - a) * t; for k in [Float(-0.100), 0.100] { let x = alongX ? p.x : p.x + k, z = alongX ? p.z + k : p.z; s.cyl(0.014, 0.09, x, 0.018, z, c.stone, seg: 7); s.cyl(0.011, 0.27, x, 0.114, z, c.main, seg: 8) } }
            for k in [Float(-0.100), 0.100] { let o = alongX ? V3(0, 0, k) : V3(k, 0, 0); s.rod(a + o + V3(0, 0.185, 0), b + o + V3(0, 0.185, 0), 0.007, c.main, seg: 4); s.rod(a + o + V3(0, 0.145, 0), b + o + V3(0, 0.145, 0), 0.005, c.main, seg: 4); s.rod(a + o + V3(0, 0.370, 0), b + o + V3(0, 0.370, 0), 0.009, jade.shade(-0.15), seg: 4) }
            s.at(m.x, 0.380, m.z) { s.gable(alongX ? len + 0.06 : 0.36, 0.100, alongX ? 0.36 : len + 0.06, 0, 0, 0, c.second, wall: c.main, alongZ: !alongX) } }
        gallery(V3(-0.10, 0, -0.52), V3(0.84, 0, -0.52), 5); gallery(V3(-0.52, 0, 0.84), V3(-0.52, 0, -0.10), 5)
        // 轉角水榭
        s.box(0.62, 0.040, 0.62, -0.50, 0.090, -0.50, c.stone.shade(0.15), bevel: 0.004); for (x, z) in [(Float(-0.74), Float(-0.74)), (-0.26, -0.74), (-0.74, -0.26), (-0.26, -0.26)] { s.cyl(0.030, 0.10, x, 0.020, z, c.stone, seg: 8); s.cyl(0.021, 0.42, x, 0.130, z, c.main, seg: 10) }; for (x, z, w, d) in [(Float(-0.50), Float(-0.74), Float(0.50), Float(0.022)), (-0.74, -0.50, 0.022, 0.50), (-0.50, -0.26, 0.50, 0.022), (-0.26, -0.50, 0.022, 0.50)] { s.box(w, 0.030, d, x, 0.51, z, jade.shade(-0.15), bevel: 0); s.box(w, 0.012, d + 0.004, x, 0.488, z, c.gold.finished(.matte), bevel: 0) }
        for (x, z, w, d) in [(Float(-0.50), Float(-0.74), Float(0.46), Float(0.012)), (-0.74, -0.50, 0.012, 0.46)] { s.box(w, 0.010, d, x, 0.20, z, c.main, bevel: 0); s.box(w, 0.010, d, x, 0.155, z, c.main, bevel: 0) }
        s.curvedRoof(0.84, 0.84, 0.27, -0.50, 0.535, -0.50, c.second, lift: 0.11, ridge: 0.02, ornament: false); s.cyl(0.020, 0.030, -0.50, 0.795, -0.50, c.gold, seg: 10); s.ball(0.034, -0.50, 0.850, -0.50, c.gold, seg: 11); s.table(c, -0.50, 0.130, -0.50, c.stone, r: 0.055); walker(s, c, -0.60, 0.130, -0.46, c.pink, 1.05); walker(s, c, -0.40, 0.130, -0.52, c.water.shade(-0.2), 1.05); walker(s, c, 0.38, 0.115, -0.50, c.white, 1.0)
        for (x, z, b) in [(Float(-0.20), Float(-0.20), c.accent as IslePaint?), (0.22, -0.18, c.accent), (0.56, -0.20, nil), (0.80, -0.16, c.accent), (-0.18, 0.20, nil), (-0.20, 0.54, c.accent), (-0.14, 0.82, nil), (0.10, -0.82, c.accent), (0.56, -0.84, c.accent), (-0.84, 0.16, c.accent), (-0.84, 0.66, nil)] { lotus(s, x, 0.036, z, 1.15, b) }; willow(s, 0.84, 0.034, -0.82, 0.6)
        for (x, z, p) in [(Float(0.40), Float(-0.14), c.vermilion), (-0.18, 0.38, c.white)] { s.ball(0.014, x, 0.038, z, p.finished(.matte), sx: 2.0, sy: 0.35, seg: 7); s.ball(0.009, x - 0.030, 0.037, z + 0.004, p.finished(.matte), sx: 1.3, sy: 0.3, seg: 5) }
    }

    private static func dyeYard(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.stone.shade(0.08)); let b = house(s, c, 0.66, 0.34, 0.36, -0.58, 0.034, -0.24, wall: c.main, tile: c.slate); s.face(b) { s.door(c, 0, 0.13, 0.21, c.accent); lattice(s, c, -0.20, 0.10, 0.12, 0.13, c.accent); lattice(s, c, 0.20, 0.10, 0.12, 0.13, c.accent); s.sign(0, 0.255, 0.22, 0.055, c.second, c.white, strokes: 3) }; s.windows(b, c, cols: 2, w: 0.09, h: 0.10, base: 0.14, .cross, sides: [.back, .left, .right], frame: c.accent)
        // 高架晾布
        for row in 0..<3 { let z: Float = -0.36 + Float(row) * 0.21, h: Float = 0.74 - Float(row) * 0.07; for x in [Float(-0.12), 0.88] { s.cyl(0.014, h, x, 0.034, z, c.accent, seg: 7) }; s.rod(V3(-0.16, h + 0.03, z), V3(0.92, h + 0.03, z), 0.010, c.accent)
            for k in 0..<5 { let x0: Float = -0.060 + Float(k) * 0.190, w: Float = 0.150, tone = [c.second, c.white, c.second.shade(0.35), c.second.shade(-0.2), c.main][(k + row * 2) % 5], light = tone.r + tone.g > 1.3, l: Float = h - 0.10 - Float((k + row) % 3) * 0.05, n = 6
                for i in 0..<n { let t0 = Float(i) / Float(n), t1 = Float(i + 1) / Float(n); func p(_ t: Float, _ dx: Float) -> V3 { V3(x0 + dx, h + 0.036 - t * l, z + 0.012 + sin(t * 4.2 + Float(k)) * 0.022 * t) }; let q = [p(t1, 0), p(t1, w), p(t0, w), p(t0, 0)]; s.polygon(q, tone); s.polygon(q.reversed(), tone.shade(-0.10))
                    if (k + row) % 2 == 0 { let m = p((t0 + t1) / 2, w / 2), ink = light ? c.second : c.white; for (dx, dy) in i % 2 == 0 ? [(Float(-0.035), Float(0)), (0.035, 0)] : [(Float(0), Float(0))] { s.ball(0.014, m.x + dx, m.y + dy, m.z, ink, sy: 1.0, sz: 0.25, seg: 7) } } } } }
        // 染缸
        for (x, z, p) in [(Float(-0.28), Float(0.20), c.second), (-0.12, 0.34, c.second.shade(-0.25)), (-0.46, 0.34, c.second.shade(0.25))] { s.cone(0.065, 0.082, 0.100, x, 0.034, z, c.wood, seg: 16); for h in [Float(0.055), 0.105] { s.ring(h < 0.08 ? 0.070 : 0.079, 0.005, x, h, z, c.iron, flat: true, seg: 18) }; s.cyl(0.072, 0.004, x, 0.128, z, p.finished(.gloss), seg: 16) }
        s.rod(V3(-0.28, 0.13, 0.20), V3(-0.22, 0.30, 0.16), 0.006, c.wood); walker(s, c, -0.38, 0.034, 0.16, c.second, 1.15); walker(s, c, 0.24, 0.034, 0.36, c.white, 1.1); for (x, k) in [(Float(0.50), 0), (0.62, 1), (0.74, 2)] { s.rod(V3(x - 0.05, 0.060, 0.36), V3(x + 0.05, 0.060, 0.36), 0.026, [c.second, c.white, c.second.shade(0.35)][k], seg: 10) }; s.box(0.40, 0.010, 0.10, 0.62, 0.030, 0.36, c.wood, bevel: 0); s.bamboo(-0.90, 0.034, 0.20, 0.50); s.bamboo(-0.83, 0.034, 0.30, 0.38)
    }

    private static func operaStage(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, jade); s.box(0.76, 0.11, 0.56, 0, 0.022, -0.12, c.stone.shade(0.05), bevel: 0.004); for i in 0..<6 { s.at(-0.31 + Float(i) * 0.124, 0.040, 0.160) { s.box(0.10, 0.060, 0.006, 0, 0, 0, c.stone.shade(-0.14), bevel: 0) } }; s.box(0.80, 0.022, 0.60, 0, 0.130, -0.12, c.wood.shade(0.15), bevel: 0.003); s.box(0.66, 0.006, 0.34, 0, 0.151, -0.02, c.main, bevel: 0)
        let y: Float = 0.152; s.box(0.70, 0.36, 0.030, 0, y, -0.34, c.wood.shade(-0.1), bevel: 0); s.at(0, y, -0.325) { s.box(0.34, 0.27, 0.008, 0, 0.03, 0, c.ink.mixed(c.main), bevel: 0); s.disc(0.10, 0.012, 0, 0.165, 0, c.lit(c.accent, day: 0.1), seg: 22); s.disc(0.060, 0.016, 0, 0.165, 0, c.main, seg: 18); for k in [Float(-0.255), 0.255] { s.box(0.10, 0.25, 0.008, k, 0, 0, c.ink, bevel: 0); let cur = [V3(k - 0.055, 0.25, 0.018), V3(k - 0.050, 0.02, 0.026), V3(k - 0.005, 0.10, 0.020), V3(k + 0.055, 0.25, 0.018)]; s.polygon(cur, c.main.shade(0.1)); s.polygon(cur.reversed(), c.main.shade(0.1)) } }
        for (x, z) in [(Float(-0.34), Float(0.14)), (0.34, 0.14), (-0.34, -0.36), (0.34, -0.36)] { s.cyl(0.022, 0.38, x, y, z, c.main, seg: 11); s.cyl(0.032, 0.022, x, y, z, c.stone, seg: 11); s.box(0.060, 0.030, 0.060, x, y + 0.35, z, jade.finished(.matte), bevel: 0.003) }; s.box(0.72, 0.040, 0.030, 0, y + 0.345, 0.14, jade.finished(.matte).shade(-0.15), bevel: 0); s.box(0.72, 0.014, 0.036, 0, y + 0.360, 0.14, c.accent, bevel: 0); for x in [Float(-0.325), 0.325] { s.box(0.030, 0.040, 0.52, x, y + 0.345, -0.11, jade.finished(.matte).shade(-0.15), bevel: 0) }; s.at(0, y + 0.285, 0.155) { s.sign(0, 0, 0.24, 0.060, c.ink, c.accent, out: 0.004, strokes: 4); s.box(0.03, 0.03, 0.01, -0.08, 0.06, -0.005, c.ink, bevel: 0); s.box(0.03, 0.03, 0.01, 0.08, 0.06, -0.005, c.ink, bevel: 0) }
        s.curvedRoof(0.90, 0.74, 0.25, 0, y + 0.385, -0.11, c.second, lift: 0.110); for x in [Float(-0.27), 0.27] { s.chochin(c, x, y + 0.270, 0.16, 0.036, c.vermilion); s.cyl(0.002, 0.05, x, y + 0.30, 0.16, c.ink, seg: 3) }
        // 花旦與武生
        s.at(-0.10, y + 0.006, 0.02) { s.cone(0.058, 0.024, 0.125, 0, 0, 0, c.pink, seg: 12); s.ball(0.030, 0, 0.150, 0, IslePaint(0.99, 0.90, 0.84), seg: 10); s.ball(0.033, 0, 0.160, -0.006, c.ink, seg: 10); for i in 0..<5 { let a = Float(i - 2) * 0.45; s.ball(0.009, sin(a) * 0.032, 0.176 + cos(a) * 0.014, 0.010, c.lit(c.accent, day: 0.2), seg: 6) }; for k in [Float(-1), 1] { let sl = [V3(k * 0.022, 0.110, 0.01), V3(k * 0.090, 0.135, 0.02), V3(k * 0.120, 0.050, 0.03), V3(k * 0.085, 0.085, 0.02)]; s.polygon(sl, c.white); s.polygon(sl.reversed(), c.white) } }
        s.at(0.12, y + 0.006, 0.0) { s.cone(0.052, 0.030, 0.120, 0, 0, 0, c.accent, seg: 12); s.ball(0.032, 0, 0.150, 0, c.main, seg: 10); s.box(0.060, 0.030, 0.050, 0, 0.166, -0.004, c.ink, bevel: 0.006); s.ball(0.010, 0, 0.205, 0, c.vermilion, seg: 6); for a in [Float(-0.5), -0.2, 0.2, 0.5] { s.at(0, 0.10, -0.030, roll: a) { s.cyl(0.002, 0.14, 0, 0, 0, c.gold, seg: 3); let f = [V3(0, 0.075, 0), V3(0.030, 0.095, 0), V3(0, 0.135, 0)]; s.polygon(f, jade); s.polygon(f.reversed(), jade) } }; s.rod(V3(0.060, 0.0, 0.03), V3(0.070, 0.22, 0.02), 0.005, c.gold) }
        for (x, z) in [(Float(-0.22), Float(0.33)), (0.20, 0.36)] { s.at(x, 0.034, z, yaw: x * 1.2) { s.hull(0.32, 0.11, 0.040, c.wood, deck: c.wood.shade(0.3), stern: 0.5); walker(s, c, -0.03, 0.038, 0, x < 0 ? c.water.shade(-0.2) : c.white, 0.85); walker(s, c, 0.06, 0.038, 0, x < 0 ? c.pink : c.gold.finished(.matte), 0.8) } }; lotus(s, 0.41, 0.036, 0.22, 0.8, c.pink); lotus(s, -0.39, 0.036, 0.20, 0.7, nil)
    }

    private static func moonGate(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass); for i in 0..<7 { s.cyl(0.050, 0.008, sin(Float(i) * 1.1) * 0.035, 0.032, -0.40 + Float(i) * 0.132, c.stone.shade(Float(i % 2) * 0.1), seg: 8) }
        // 圓洞白牆
        let r: Float = 0.185, cy: Float = 0.225, w: Float = 0.46, h: Float = 0.46, z: Float = -0.04, t: Float = 0.055, n = 28
        for side in [Float(1), -1] { for i in 0..<n { let a0 = Float(i) / Float(n) * 2 * .pi, a1 = Float(i + 1) / Float(n) * 2 * .pi; func out(_ a: Float) -> V3 { let dx = cos(a), dy = sin(a), kx = abs(dx) < 1e-4 ? 99 : w / abs(dx), ky = abs(dy) < 1e-4 ? 99 : (dy > 0 ? h - cy : cy - 0.0) / abs(dy), k = min(kx, ky); return V3(dx * k, 0.034 + cy + dy * k, z + side * t / 2) }; func inn(_ a: Float) -> V3 { V3(cos(a) * r, 0.034 + cy + sin(a) * r, z + side * t / 2) }
            let q = [inn(a0), out(a0), out(a1), inn(a1)]; s.polygon(side > 0 ? q : q.reversed(), c.main); if side > 0 { let d = V3(0, 0, -t); s.polygon([inn(a1), inn(a1) + d, inn(a0) + d, inn(a0)], c.stone) } } }
        for (sx, sy, dx, dy) in [(w, Float(0), Float(0), h), (-w, h, 0, -h)] { let a = V3(sx, 0.034 + sy, z), b = V3(sx + dx, 0.034 + sy + dy, z), f = V3(0, 0, t / 2); s.polygon([a + f, a - f, b - f, b + f], c.main.shade(-0.05)) }
        for side in [t / 2 + 0.003, -t / 2 - 0.003] { s.ring(r + 0.008, 0.012, 0, 0.034 + cy, z + side, c.second, seg: 36) }
        s.box(0.94, 0.022, 0.13, 0, 0.494, z, c.second, bevel: 0.003); s.prism([(-0.065, 0), (0.065, 0), (0, 0.055)].map { ($0.0 + z, $0.1 + 0.515) }, from: -0.47, to: 0.47, c.second.shade(0.1)); for i in 0..<15 { s.box(0.010, 0.012, 0.136, -0.455 + Float(i) * 0.065, 0.510, z, c.second.shade(0.22), bevel: 0) }; s.rod(V3(-0.47, 0.574, z), V3(0.47, 0.574, z), 0.013, c.second.shade(-0.1))
        for x in [Float(-0.33), 0.33] { for yaw in [Float(0), .pi] { s.at(0, 0, z, yaw: yaw) { s.at(x, 0.27, t / 2) { s.box(0.130, 0.130, 0.008, 0, -0.065, 0, c.second, bevel: 0); s.box(0.108, 0.108, 0.011, 0, -0.054, 0, jade.finished(.matte).shade(-0.2), bevel: 0); for a in [Float.pi / 4, -Float.pi / 4] { s.at(0, 0, 0, roll: a) { s.box(0.008, 0.110, 0.015, 0, -0.055, 0, c.main, bevel: 0) } }; s.ring(0.030, 0.005, 0, 0, 0.006, c.main, seg: 14) } } } }
        // 前後造景
        taihu(s, 0.27, 0.034, 0.22, 1.1); taihu(s, 0.02, 0.034, -0.36, 0.85); s.bamboo(-0.38, 0.034, -0.24, 0.62); s.bamboo(-0.28, 0.034, -0.32, 0.50); s.bamboo(0.33, 0.034, -0.26, 0.50); plum(s, c, -0.30, 0.034, 0.20, 1.05, c.pink); walker(s, c, 0.02, 0.042, 0.20, c.water.shade(-0.1), 1.2, umbrella: c.vermilion); s.bush(c, -0.40, 0.034, 0.36, 0.055); s.bush(c, 0.40, 0.034, 0.38, 0.045, flower: c.pink); IsleScenery.flowers(s, -0.16, 0.034, 0.38, c.white)
    }

    private static func canalRow(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, jade); s.box(2.94, 0.075, 0.46, 0, 0.022, -0.25, c.stone.shade(0.02), bevel: 0.004); for i in 0..<20 { s.at(-1.40 + Float(i) * 0.147, 0.028, -0.020) { s.box(0.130, 0.028, 0.006, (i % 2 == 0 ? 0.0 : 0.01), 0, 0, c.stone.shade(-0.12), bevel: 0); s.box(0.130, 0.028, 0.006, 0, 0.034, 0, c.stone.shade(0.12), bevel: 0) } }
        let y: Float = 0.097, data: [(Float, Float, Float, Float, Bool)] = [(-1.18, 0.48, 0.36, 0.34, true), (-0.68, 0.48, 0.52, 0.36, false), (-0.18, 0.48, 0.40, 0.34, true), (0.72, 0.50, 0.54, 0.36, true), (1.22, 0.44, 0.38, 0.34, false)]
        for (i, d) in data.enumerated() { let b = house(s, c, d.1, d.2, d.3, d.0, y, -0.28, wall: c.main.shade(Float(i % 2) * -0.03), tile: c.second, steps: d.4)
            s.face(b) { if d.2 > 0.45 { for r in 0..<2 { for k in [Float(-0.12), 0.12] { lattice(s, c, k, 0.075 + Float(r) * 0.245, 0.14, r == 0 ? 0.13 : 0.14, c.accent) } }; s.box(0.44, 0.014, 0.085, 0, 0.255, 0, c.accent, bevel: 0); for k in 0..<9 { s.box(0.006, 0.060, 0.006, -0.21 + Float(k) * 0.0525, 0.267, 0.080, c.accent, bevel: 0) }; s.box(0.44, 0.010, 0.012, 0, 0.325, 0.077, c.accent, bevel: 0); for k in [Float(-0.16), 0.0, 0.16] { s.ball(0.022, k, 0.290, 0.055, c.leaf, seg: 7); s.ball(0.011, k, 0.308, 0.064, c.pink, seg: 5) } } else { lattice(s, c, -0.11, 0.12, 0.14, 0.13, c.accent); s.door(c, 0.11, 0.11, 0.20, c.accent, step: false); s.at(0, 0, 0) { s.box(0.42, 0.012, 0.075, 0, 0.275, 0, c.second, bevel: 0) } } }
            s.windows(b, c, cols: 2, rows: d.2 > 0.45 ? 2 : 1, w: 0.09, h: 0.10, base: 0.13, step: 0.22, .cross, sides: i == 0 ? [.back, .left] : (i == 4 ? [.back, .right] : [.back]), frame: c.accent)
            if i % 2 == 1 { s.chochin(c, d.0 - 0.18, y + 0.19, -0.055, 0.026, c.vermilion); s.chochin(c, d.0 + 0.18, y + 0.19, -0.055, 0.026, c.vermilion); for k in [Float(-0.18), 0.18] { s.cyl(0.002, 0.05, d.0 + k, y + 0.21, -0.055, c.ink, seg: 3) } } else { s.chochin(c, d.0 + 0.0, y + 0.225, -0.060, 0.024, c.vermilion) } }
        // 河埠頭石階與小橋
        for k in 0..<4 { s.box(0.24, 0.085 - Float(k) * 0.018, 0.05, 0.27, 0.014, 0.000 + Float(k) * 0.045, c.stone.shade(0.1 - Float(k) * 0.05), bevel: 0.002) }; plum(s, c, 0.27, y, -0.30, 1.35, c.pink); walker(s, c, 0.24, 0.070, 0.075, c.water.shade(-0.1), 1.0); s.cyl(0.030, 0.026, 0.33, 0.070, 0.06, c.wood, seg: 10)
        // 船
        for (x, z, yaw, k) in [(Float(-0.78), Float(0.25), Float(0.06), Float(1)), (0.92, 0.28, .pi - 0.05, 0.95)] { s.at(x, 0.034, z, yaw: yaw) { s.hull(0.66 * k, 0.17, 0.065, c.wood, deck: c.wood.shade(0.3), stern: 0.45); for q in 0..<2 { s.at(-0.10 + Float(q) * 0.135, 0.062, 0) { let n = 8, r: Float = 0.082, l: Float = 0.140; for i in 0..<n { let a0 = Float(i) / Float(n) * .pi, a1 = Float(i + 1) / Float(n) * .pi, p = V3(-l / 2, sin(a0) * r * 1.15, cos(a0) * r), w = V3(-l / 2, sin(a1) * r * 1.15, cos(a1) * r), d = V3(l, 0, 0); s.polygon([p, p + d, w + d, w], c.second.shade(Float((i + q) % 2) * 0.12)); s.polygon([w, w + d, p + d, p], c.wood) } } }; s.at(-0.25 * k, 0.062, 0) { walker(s, c, 0, 0, 0, IslePaint(0.38, 0.50, 0.60), 1.0); s.cone(0.044, 0.003, 0.030, 0, 0.122, -0.004, IslePaint(0.86, 0.72, 0.46), seg: 11) }; s.rod(V3(-0.20 * k, 0.20, 0.05), V3(-0.31 * k, 0.0, 0.14), 0.005, c.wood) } }
        for (x, z, b) in [(Float(-1.34), Float(0.36), c.pink as IslePaint?), (-0.22, 0.38, c.pink), (-0.06, 0.24, nil), (0.46, 0.38, c.pink), (1.36, 0.22, nil), (1.34, 0.40, c.pink), (-1.30, 0.14, nil)] { lotus(s, x, 0.036, z, 1.0, b) }; for i in 0..<14 { s.box(0.12, 0.004, 0.010, -1.36 + Float(i) * 0.205, 0.035, 0.08 + IsleScenery.noise(i, 3) * 0.36, jade.shade(0.3), bevel: 0) }
    }

    private static func mistPagoda(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass); s.at(0, 0.034, -0.04, yaw: .pi / 8) { s.cyl(0.40, 0.030, 0, 0, 0, c.stone, seg: 8); s.cyl(0.34, 0.035, 0, 0.030, 0, c.stone.shade(0.14), seg: 8) }; s.steps(0, 0.35, 0.18, 0.055, 3, c.stone.shade(0.1), run: 0.035, y: 0.034)
        var y: Float = 0.098
        for k in 0..<5 { let r: Float = 0.235 - Float(k) * 0.030, h: Float = 0.185 - Float(k) * 0.012, reach = r * cos(Float.pi / 8)
            s.at(0, y, -0.04) { s.at(0, 0, 0, yaw: .pi / 8) { s.cyl(r, h + 0.046, 0, 0, 0, c.main, seg: 8) }
                for i in 0..<8 { let a = Float(i) * .pi / 4; s.at(0, 0, 0, yaw: a) { s.at(0, 0, reach) { let w = r * 0.765; if i % 2 == 0 { s.box(w * 0.50, h * 0.66, 0.008, 0, 0.004, 0, c.white, bevel: 0); s.disc(w * 0.25, 0.008, 0, 0.004 + h * 0.66, -0.004, c.white, seg: 14); s.box(w * 0.38, h * 0.62, 0.012, 0, 0.004, 0, k == 0 && i == 0 ? c.darkWood : c.window, bevel: 0); s.disc(w * 0.19, 0.012, 0, 0.004 + h * 0.62, -0.006, k == 0 && i == 0 ? c.darkWood : c.window, seg: 12) } else { s.box(w * 0.46, h * 0.44, 0.008, 0, h * 0.28, 0, c.white, bevel: 0); s.box(w * 0.36, h * 0.34, 0.011, 0, h * 0.33, 0, c.wood, bevel: 0) } } }; s.at(0, 0, 0, yaw: a + .pi / 8) { s.cyl(0.011, h, 0, 0, r - 0.003, c.white, seg: 6) } }
                // 八角飛簷
                let ro = r + 0.105, ri = r * 0.80, lift: Float = 0.030, ey: Float = h - 0.006, top: Float = h + 0.062
                for i in 0..<8 { let a0 = (Float(i) + 0.5) * .pi / 4, a1 = a0 + .pi / 4, am = (a0 + a1) / 2; func e(_ a: Float, _ rr: Float, _ yy: Float) -> V3 { V3(sin(a) * rr, yy, cos(a) * rr) }; let c0 = e(a0, ro + 0.014, ey + lift), c1 = e(a1, ro + 0.014, ey + lift), m = e(am, ro * 0.915, ey), t0 = e(a0, ri, top), t1 = e(a1, ri, top), u = V3(0, 0.014, 0); let tone = c.second.shade(Float(i % 2) * 0.10); for f in [[c0 + u, m + u, t0], [m + u, c1 + u, t1], [m + u, t1, t0]] { s.polygon(f, tone) }; for f in [[m, c0, t0], [c1, m, t1], [t1, m, t0]] { s.polygon(f, c.main.shade(-0.25)) }; for f in [[c0, m, m + u, c0 + u], [m, c1, c1 + u, m + u]] { s.polygon(f, c.accent) }; s.rod(c0 + u, t0, 0.007, c.second.shade(0.2), seg: 4); s.cone(0.009, 0.004, 0.018, c0.x * 0.985, c0.y - 0.020, c0.z * 0.985, c.accent, seg: 6) }
                s.at(0, top - 0.020, 0, yaw: .pi / 8) { s.cyl(ri, 0.024, 0, 0, 0, c.white, seg: 8) } }
            y += h + 0.058 }
        s.at(0, y - 0.004, -0.04) { s.cone(0.085, 0.030, 0.085, 0, 0, 0, c.second, seg: 8); s.lathe([(0.026, 0), (0.036, 0.022), (0.018, 0.045)], 0, 0.080, 0, c.accent, seg: 12); s.cyl(0.007, 0.20, 0, 0.115, 0, c.accent, seg: 6); for i in 0..<4 { s.ring(0.026 - Float(i) * 0.004, 0.005, 0, 0.145 + Float(i) * 0.032, 0, c.accent, flat: true, seg: 12) }; s.ball(0.016, 0, 0.320, 0, c.accent, seg: 8) }
        // 塔腰雲霧
        s.moving(.sway(angle: 0.03), 0, 0.58, -0.04) { for (x, z, r) in [(Float(-0.27), Float(0.16), Float(0.060)), (-0.18, 0.22, 0.075), (-0.08, 0.25, 0.055), (0.24, 0.12, 0.060), (0.31, 0.05, 0.048)] { s.ball(r, x, 0, z, c.white.faded(0.72), sx: 1.5, sy: 0.5, seg: 12) } }
        willow(s, -0.38, 0.034, 0.24, 0.72); s.tree(c, 0.36, 0.034, 0.30, 0.60); s.bush(c, 0.41, 0.034, -0.38, 0.055); s.bush(c, -0.40, 0.034, -0.38, 0.06, flower: c.pink); walker(s, c, 0.15, 0.034, 0.405, c.water.shade(-0.2), 0.90, umbrella: c.gold.finished(.matte))
    }

    private static func cloudGarden(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.grass)
        // 中央水池：不規則邊
        let pool: [(x: Float, z: Float)] = [(-0.58, -0.02), (-0.30, -0.20), (0.06, -0.14), (0.40, -0.26), (0.66, -0.08), (0.68, 0.26), (0.44, 0.50), (0.06, 0.46), (-0.16, 0.60), (-0.50, 0.50), (-0.66, 0.24)]
        s.plate(pool.map { ($0.x * 1.06, $0.z * 1.06) }, 0.032, 0.010, c.stone); s.plate(pool, 0.034, 0.012, jade); for (i, p) in pool.enumerated() { let q = pool[(i + 1) % pool.count]; for k in 0..<3 { let t = Float(k) / 3, j = i * 3 + k; s.ball(0.040 + IsleScenery.noise(j, 2) * 0.028, (p.x + (q.x - p.x) * t) * 1.05, 0.044, (p.z + (q.z - p.z) * t) * 1.05, c.stone.shade(IsleScenery.noise(j, 6) * 0.3 - 0.15), sy: 0.7, seg: 7) } }
        // 主廳（後方）
        s.box(0.94, 0.045, 0.52, -0.18, 0.034, -0.62, c.stone.shade(0.15), bevel: 0.004); let y: Float = 0.079, hall = s.block(0.72, 0.28, 0.32, -0.18, y, -0.66, c.main, bevel: 0.004); s.face(hall) { for k in 0..<5 { lattice(s, c, -0.282 + Float(k) * 0.141, 0.008, 0.126, 0.235, c.accent) } }; for side in [IsleSide.left, .right, .back] { s.face(hall, side) { let n = side == .back ? 3 : 1; for k in 0..<n { lattice(s, c, (Float(k) - Float(n - 1) / 2) * 0.22, 0.08, 0.13, 0.13, c.accent) } } }; for k in 0..<5 { s.cyl(0.018, 0.29, -0.56 + Float(k) * 0.19, y, -0.415, c.accent, seg: 9) }; s.box(0.80, 0.030, 0.024, -0.18, y + 0.275, -0.415, jade.finished(.matte).shade(-0.2), bevel: 0); s.curvedRoof(1.02, 0.74, 0.25, -0.18, y + 0.285, -0.60, c.second, lift: 0.095); s.at(-0.18, y + 0.215, -0.400) { s.sign(0, 0, 0.24, 0.062, c.ink, c.gold, out: 0.004, strokes: 4) }
        // 湖心亭與曲橋
        s.cyl(0.15, 0.060, 0.28, 0.030, 0.12, c.stone.shade(0.1), seg: 6); for i in 0..<6 { let a = Float(i) * .pi / 3 + .pi / 6; s.cyl(0.011, 0.27, 0.28 + cos(a) * 0.115, 0.088, 0.12 + sin(a) * 0.115, c.accent, seg: 7) }; for i in 0..<6 where i != 2 { let a0 = Float(i) * .pi / 3 + .pi / 6, a1 = a0 + .pi / 3; for h in [Float(0.120), 0.150, 0.350] { s.rod(V3(0.28 + cos(a0) * 0.115, h, 0.12 + sin(a0) * 0.115), V3(0.28 + cos(a1) * 0.115, h, 0.12 + sin(a1) * 0.115), h > 0.3 ? 0.010 : 0.005, h > 0.3 ? jade.shade(-0.2) : c.accent, seg: 4) } }
        for i in 0..<6 { let a0 = Float(i) * .pi / 3 + .pi / 6, a1 = a0 + .pi / 3, am = (a0 + a1) / 2; func p(_ a: Float, _ r: Float, _ h: Float) -> V3 { V3(0.28 + cos(a) * r, h, 0.12 + sin(a) * r) }; let c0 = p(a0, 0.215, 0.395), c1 = p(a1, 0.215, 0.395), m = p(am, 0.165, 0.350), u0 = p(a0, 0.095, 0.425), u1 = p(a1, 0.095, 0.425), t = V3(0.28, 0.560, 0.12), up = V3(0, 0.012, 0), tone = c.second.shade(Float(i % 2) * 0.1); for f in [[m + up, c0 + up, u0], [c1 + up, m + up, u1], [u1, m + up, u0], [u1, u0, t]] { s.polygon(f, tone) }; for f in [[c0, m, u0], [m, c1, u1], [m, u1, u0]] { s.polygon(f, c.accent.shade(-0.2)) }; for f in [[m, c0, c0 + up, m + up], [c1, m, m + up, c1 + up]] { s.polygon(f, c.second.shade(-0.2)) }; s.rod(c0 + up, u0, 0.007, c.second.shade(0.2), seg: 4); s.rod(u0, t, 0.007, c.second.shade(0.2), seg: 4) }; s.ball(0.024, 0.28, 0.575, 0.12, c.gold, seg: 9); s.table(c, 0.28, 0.090, 0.12, c.stone, r: 0.034)
        let path: [V3] = [V3(0.14, 0.075, 0.16), V3(-0.06, 0.075, 0.04), V3(-0.22, 0.075, 0.20), V3(-0.40, 0.075, 0.08), V3(-0.66, 0.075, 0.16)]; for i in 0..<(path.count - 1) { let a = path[i], b = path[i + 1], d = b - a, l = (d.x * d.x + d.z * d.z).squareRoot(), yaw = atan2(-d.z, d.x); s.at((a.x + b.x) / 2, 0.070, (a.z + b.z) / 2, yaw: yaw) { s.box(l + 0.05, 0.016, 0.085, 0, 0, 0, c.stone.shade(0.25 - Float(i % 2) * 0.05), bevel: 0.002); for k in [Float(-0.036), 0.036] { s.box(l, 0.006, 0.006, 0, 0.050, k, c.accent, bevel: 0) } }; for p in [a, b] { s.cyl(0.010, 0.055, p.x, 0.025, p.z, c.stone, seg: 6); s.box(0.012, 0.050, 0.012, p.x, 0.082, p.z, c.accent, bevel: 0) } }
        walker(s, c, -0.14, 0.086, 0.12, c.pink, 0.95, umbrella: c.vermilion); walker(s, c, -0.52, 0.086, 0.12, c.water.shade(-0.2), 0.95)
        // 圍牆、月洞門（右前）、花窗
        for (x, z, w, d) in [(Float(-0.945), Float(0.0), Float(0.040), Float(1.86)), (0.62, -0.945, 0.64, 0.040), (-0.50, 0.930, 0.84, 0.040), (0.72, 0.930, 0.42, 0.040)] { s.box(w, 0.19, d, x, 0.034, z, c.main, bevel: 0); s.box(w + (w > d ? 0 : 0.040), 0.018, d + (w > d ? 0.040 : 0), x, 0.224, z, c.second, bevel: 0.002); s.box(w + (w > d ? 0 : 0.014), 0.018, d + (w > d ? 0.014 : 0), x, 0.242, z, c.second.shade(0.12), bevel: 0.002) }
        for (i, x) in [Float(-0.76), -0.50, -0.24, 0.72].enumerated() { s.at(x, 0.135, 0.950) { if i % 2 == 0 { s.disc(0.048, 0.007, 0, 0, 0, c.second, seg: 16); s.disc(0.038, 0.010, 0, 0, 0, jade.finished(.matte).shade(-0.2), seg: 16) } else { s.box(0.085, 0.085, 0.007, 0, -0.042, 0, c.second, bevel: 0); s.box(0.068, 0.068, 0.010, 0, -0.034, 0, jade.finished(.matte).shade(-0.2), bevel: 0) }; for a in [Float.pi / 4, -Float.pi / 4] { s.at(0, 0, 0, roll: a) { s.box(0.005, 0.066, 0.014, 0, -0.033, 0, c.main, bevel: 0) } } } }
        for x in [Float(-0.06), 0.49] { s.box(0.050, 0.34, 0.055, x, 0.034, 0.925, c.main, bevel: 0) }; s.box(0.60, 0.10, 0.050, 0.215, 0.30, 0.925, c.main, bevel: 0); s.curvedRoof(0.74, 0.15, 0.075, 0.215, 0.395, 0.915, c.second, lift: 0.030, ornament: false); s.at(0.215, 0.315, 0.950) { s.sign(0, 0, 0.22, 0.062, c.second, c.white, strokes: 3) }; for i in 0..<4 { s.cyl(0.055, 0.008, 0.215 + sin(Float(i) * 1.3) * 0.03, 0.032, 0.60 + Float(i) * 0.10, c.stone.shade(Float(i % 2) * 0.1), seg: 8) }
        // 假山、竹、梅、柳、錦鯉
        taihu(s, 0.62, 0.034, -0.56, 1.7); taihu(s, 0.44, 0.034, -0.70, 1.2); s.bamboo(0.84, 0.034, -0.78, 0.72); s.bamboo(0.74, 0.034, -0.84, 0.60); s.bamboo(0.82, 0.034, -0.62, 0.55); plum(s, c, -0.76, 0.034, 0.66, 1.5, c.pink); willow(s, 0.80, 0.034, 0.46, 1.05); s.tree(c, -0.80, 0.034, -0.30, 1.0, IslePaint(0.90, 0.46, 0.26)); s.bush(c, -0.44, 0.034, 0.76, 0.055, flower: c.pink); s.bush(c, 0.66, 0.034, 0.76, 0.060); IsleScenery.flowers(s, -0.16, 0.034, 0.74, c.pink)
        for (x, z, b) in [(Float(-0.46), Float(0.34), c.pink as IslePaint?), (-0.24, 0.42, nil), (0.50, 0.30, c.pink), (0.46, -0.10, nil), (0.14, 0.34, c.pink), (-0.28, -0.08, c.pink)] { lotus(s, x, 0.047, z, 1.0, b) }; for (x, z, p) in [(Float(0.02), Float(0.24), c.vermilion), (0.10, 0.20, c.white), (-0.08, 0.34, c.vermilion)] { s.ball(0.013, x, 0.048, z, p.finished(.matte), sx: 2.1, sy: 0.35, seg: 7) }
    }
}
