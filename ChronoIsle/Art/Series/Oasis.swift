import Foundation

/// 沙海拾光：駝鈴、泥牆與月光下的泉水。
extension IsleSeriesArt {
    static let oasis: [IsleSeriesArt] = [
        IsleSeriesArt(.oasis, "palm_well", "棕櫚水井", .ed1Common, .single, "#D9A066", "#3FA7A0", "#5E9E4A", "走了很遠的人，都先在這裡坐下", palmWell),
        IsleSeriesArt(.oasis, "clay_house", "泥磚小屋", .ed1Common, .single, "#DDA469", "#2F7F93", "#C85A3C", "牆很厚，正午也涼得像清晨", clayHouse),
        IsleSeriesArt(.oasis, "camel_rest", "駱駝驛站", .ed1Common, .single, "#C98F58", "#C8453B", "#E8B84A", "牠不急，所以走得到", camelRest),
        IsleSeriesArt(.oasis, "spice_stall", "香料攤", .ed1Common, .single, "#8C4A7C", "#E8B84A", "#D9603B", "薑黃、番紅花，和一點點故事", spiceStall),
        IsleSeriesArt(.oasis, "nomad_tent", "星夜帳篷", .ed1Common, .single, "#B23B3B", "#F3E3C3", "#2F5F8A", "沒有屋頂的晚上，星星最多", nomadTent),
        IsleSeriesArt(.oasis, "desert_caravan", "遠行駝隊", .ed2Craft, .trio, "#C98F58", "#2F7F93", "#C8453B", "一步一個腳印，風再慢慢收走", caravan),
        IsleSeriesArt(.oasis, "wind_tower", "捕風塔", .ed2Craft, .single, "#E3B784", "#2F7F93", "#8A5A34", "四百年前的冷氣，不用插電", windTower),
        IsleSeriesArt(.oasis, "sand_sailer", "沙海帆車", .ed2Craft, .duo, "#F3E3C3", "#D9603B", "#2F7F93", "有風的時候，沙漠就是海", sandSailer),
        IsleSeriesArt(.oasis, "sun_dial", "日晷廣場", .ed2Craft, .single, "#E3C08E", "#2F7F93", "#E8B84A", "影子走得很準，也從不催人", sunDial),
        IsleSeriesArt(.oasis, "golden_pyramid", "金頂金字塔", .ed3Landmark, .square, "#E6BE7E", "#F2C14E", "#2F7F93", "一塊石頭一塊石頭，就到了天上", pyramid),
        IsleSeriesArt(.oasis, "rose_city", "玫瑰石城", .ed3Landmark, .duo, "#D98568", "#B85F4A", "#E8B84A", "轉過最後一道峽谷，它就在那裡", roseCity),
        IsleSeriesArt(.oasis, "moon_palace", "月泉宮", .ed4Wonder, .block, "#F6E8CF", "#2E8C9E", "#E8B84A", "滿月那晚，泉水裡有另一座宮殿", moonPalace),
    ]

    private static let dune = IslePaint(0.93, 0.78, 0.53)

    private static func drift(_ s: IsleSculptor, _ x: Float, _ z: Float, _ r: Float, _ t: Float = 0, sx: Float = 1.3, sy: Float = 0.22) {
        s.ball(r, x, 0.030, z, dune.shade(t), sx: sx, sy: sy, from: 0.5, to: 1, seg: 16)
    }

    private static func traveler(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ robe: IslePaint, _ wrap: IslePaint, _ k: Float = 1) {
        s.at(x, y, z) { s.cone(0.038 * k, 0.022 * k, 0.105 * k, 0, 0, 0, robe, seg: 10); s.ball(0.025 * k, 0, 0.124 * k, 0, IslePaint(0.86, 0.66, 0.50), seg: 9); s.ball(0.029 * k, 0, 0.137 * k, -0.003 * k, wrap, sy: 0.72, seg: 10) }
    }

    /// 頭朝 +x 的駱駝；`kneel` 時跪坐在沙上。
    private static func camel(_ s: IsleSculptor, _ c: IslePalette, _ x: Float, _ z: Float, _ yaw: Float, _ k: Float = 1, _ saddle: IslePaint, kneel: Bool = false) {
        let fur = IslePaint(0.80, 0.60, 0.38)
        s.at(x, 0.034, z, yaw: yaw) { let y: Float = (kneel ? 0.055 : 0.165) * k
            s.ball(0.075 * k, 0, y, 0, fur, sx: 1.65, sy: 0.85, sz: 0.85, seg: 14); s.ball(0.050 * k, -0.01 * k, y + 0.062 * k, 0, fur.shade(-0.05), sy: 1.05, seg: 12)
            s.rod(V3(0.095, 0, 0) * k + V3(0, y, 0), V3(0.165, 0.015, 0) * k + V3(0, y, 0), 0.030 * k, fur, seg: 9); s.rod(V3(0.165, 0.015, 0) * k + V3(0, y, 0), V3(0.195, 0.125, 0) * k + V3(0, y, 0), 0.025 * k, fur, seg: 9); s.ball(0.029 * k, 0.215 * k, y + 0.140 * k, 0, fur, sx: 1.55, seg: 10); s.ball(0.020 * k, 0.245 * k, y + 0.130 * k, 0, fur.shade(0.15), sx: 1.2, seg: 8)
            for e in [Float(-1), 1] { s.cone(0.009 * k, 0.002 * k, 0.026 * k, 0.190 * k, y + 0.155 * k, e * 0.017 * k, fur.shade(-0.1), seg: 5); s.ball(0.005 * k, 0.222 * k, y + 0.150 * k, e * 0.024 * k, c.ink, seg: 5) }
            for (dx, dz) in [(Float(-0.085), Float(-0.035)), (-0.085, 0.035), (0.080, -0.035), (0.080, 0.035)] { if kneel { s.rod(V3((dx - 0.02) * k, 0.018 * k, dz * 1.5 * k), V3((dx + 0.05) * k, 0.018 * k, dz * 1.5 * k), 0.016 * k, fur.shade(-0.08), seg: 7) } else { s.rod(V3(dx * k, y, dz * k), V3(dx * k, 0.012 * k, dz * k), 0.015 * k, fur.shade(-0.08), seg: 7); s.ball(0.019 * k, (dx + 0.004) * k, 0.012 * k, dz * k, fur.shade(-0.2), sy: 0.6, seg: 7) } }
            s.rod(V3(-0.118 * k, y + 0.01 * k, 0), V3(-0.145 * k, y - 0.055 * k, 0), 0.006 * k, fur.shade(-0.1), seg: 5)
            s.box(0.095 * k, 0.014 * k, 0.140 * k, -0.01 * k, y + 0.060 * k, 0, saddle, bevel: 0.002); for e in [Float(-1), 1] { s.box(0.095 * k, 0.075 * k, 0.010 * k, -0.01 * k, y - 0.012 * k, e * 0.070 * k, saddle, bevel: 0); s.box(0.096 * k, 0.012 * k, 0.012 * k, -0.01 * k, y + 0.004 * k, e * 0.070 * k, c.gold.finished(.matte), bevel: 0) }; s.ball(0.045 * k, -0.01 * k, y + 0.088 * k, 0, saddle.shade(0.15), sx: 1.1, sy: 0.55, seg: 10) }
    }

    /// 伊斯蘭式尖拱開口，以目前面為基準。
    private static func pointed(_ s: IsleSculptor, _ x: Float, _ y: Float, _ w: Float, _ h: Float, _ frame: IslePaint, _ inside: IslePaint, out: Float = 0.014) {
        func arch(_ w: Float, _ h: Float, _ z: Float, _ p: IslePaint) { let r = w * 0.5, body = h - w * 0.72; var pts = [V3(x - r, y, z), V3(x + r, y, z), V3(x + r, y + body, z)]; for k in 1...6 { let t = Float(k) / 6; pts.append(V3(x + r * cos(t * .pi / 2), y + body + w * 0.72 * pow(t, 0.72), z)) }; for k in 1...6 { let t = 1 - Float(k) / 6; pts.append(V3(x - r * cos(t * .pi / 2), y + body + w * 0.72 * pow(max(t, 0), 0.72), z)) }; s.polygon(pts, p) }
        arch(w + 0.030, h + 0.018, out * 0.7, frame); arch(w, h, out, inside)
    }

    private static func beams(_ s: IsleSculptor, _ b: IsleBlock, _ n: Int, _ y: Float, _ wood: IslePaint) {
        for side in IsleSide.allCases { s.face(b, side) { let w = b.width(side), m = max(2, Int(Float(n) * w / b.w)); for i in 0..<m { s.rod(V3(w * ((Float(i) + 0.5) / Float(m) - 0.5), y, -0.01), V3(w * ((Float(i) + 0.5) / Float(m) - 0.5), y, 0.035), 0.009, wood, seg: 6) } } }
    }

    private static func palmWell(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); drift(s, -0.30, -0.34, 0.15, 0.06); drift(s, 0.34, 0.36, 0.10, -0.03)
        s.ball(0.26, 0.20, 0.030, 0.20, c.grass, sx: 1.1, sy: 0.06, seg: 20); s.ball(0.20, 0.22, 0.036, 0.20, c.second.finished(.gloss), sx: 1.1, sy: 0.05, seg: 20); for i in 0..<9 { let a = Float(i) * 0.7 + 0.4; s.ball(0.022 + Float(i % 3) * 0.008, 0.20 + cos(a) * 0.235, 0.046, 0.20 + sin(a) * 0.210, c.stone.shade(Float(i % 2) * -0.1), sy: 0.7, seg: 7) }; for (x, z) in [(Float(0.06), Float(0.34)), (0.38, 0.06)] { for k in 0..<5 { s.rod(V3(x, 0.03, z), V3(x + Float(k - 2) * 0.014, 0.13 + Float(k % 3) * 0.02, z + Float(k % 2) * 0.01), 0.004, c.leaf, seg: 4) } }
        // 井
        s.cyl(0.140, 0.120, -0.16, 0.034, -0.06, c.main, seg: 18); for r in 0..<2 { for i in 0..<9 { let a = (Float(i) + Float(r) * 0.5) / 9 * 2 * .pi; s.at(-0.16, 0.046 + Float(r) * 0.050, -0.06, yaw: a) { s.box(0.075, 0.036, 0.008, 0, 0, 0.1385, c.main.shade(r == 0 ? -0.12 : 0.12), bevel: 0) } } }; s.cyl(0.150, 0.022, -0.16, 0.150, -0.06, c.main.shade(0.2), seg: 18); s.cyl(0.110, 0.004, -0.16, 0.170, -0.06, c.second.shade(-0.3), seg: 16)
        for x in [Float(-0.29), -0.03] { s.cyl(0.014, 0.37, x, 0.034, -0.06, c.wood, seg: 7) }; s.rod(V3(-0.31, 0.36, -0.06), V3(-0.01, 0.36, -0.06), 0.014, c.wood); s.at(-0.16, 0.40, -0.06) { s.gable(0.36, 0.10, 0.26, 0, 0, 0, c.accent.shade(-0.1), wall: c.wood) }; s.cyl(0.003, 0.14, -0.16, 0.22, -0.06, c.cream, seg: 4); s.cone(0.026, 0.034, 0.05, -0.16, 0.180, -0.06, c.wood.shade(0.2), seg: 10); s.rod(V3(-0.01, 0.36, -0.06), V3(0.02, 0.32, -0.06), 0.006, c.iron)
        IsleScenery.palm(s, -0.26, 0.034, -0.27, 0.62, lean: V3(0.03, 0, 0.02)); IsleScenery.palm(s, 0.32, 0.034, -0.24, 0.56, lean: V3(-0.03, 0, 0.03)); for (x, k) in [(Float(-0.36), Float(1)), (-0.28, 0.75)] { s.lathe([(0.018, 0), (0.040, 0.030), (0.036, 0.062), (0.016, 0.082), (0.022, 0.095)], x, 0.034, 0.22, c.accent.shade(k < 1 ? 0.5 : -0.2), seg: 12) }
        traveler(s, -0.14, 0.034, 0.22, c.white, c.second)
    }

    private static func clayHouse(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); drift(s, 0.34, 0.36, 0.11, 0.05)
        let a = s.block(0.62, 0.34, 0.50, -0.06, 0.034, -0.12, c.main, bevel: 0.022), b = s.block(0.34, 0.27, 0.30, -0.19, a.top, -0.20, c.main.shade(0.06), bevel: 0.020)
        s.face(a) { s.at(0.10, 0, 0) { pointed(s, 0, 0, 0.13, 0.22, c.second, c.wood.shade(-0.1)) }; s.window(c, -0.16, 0.13, 0.09, 0.10, .arch, frame: c.second) }; s.windows(a, c, cols: 2, w: 0.085, h: 0.10, base: 0.14, .arch, sides: [.right, .left, .back], frame: c.second); s.windows(b, c, cols: 1, w: 0.085, h: 0.10, base: 0.09, .arch, sides: [.front, .left, .back], frame: c.second); s.face(b, .right) { s.door(c, 0, 0.09, 0.16, c.second, arch: true, step: false) }
        beams(s, a, 6, 0.285, c.wood); beams(s, b, 4, 0.215, c.wood)
        for (k, p) in [(a, c.main.shade(0.05)), (b, c.main.shade(0.12))] { for side in IsleSide.allCases { s.face(k, side) { let w = k.width(side); for q in [Float(-0.5), 0.5] { s.cone(0.026, 0.010, 0.060, q * (w - 0.05), k.h, -0.028, p, seg: 7) } } } }
        // 屋頂地毯、遮陽布
        s.box(0.20, 0.006, 0.14, 0.13, a.top, -0.14, c.accent, bevel: 0); s.box(0.15, 0.008, 0.10, 0.13, a.top, -0.14, c.gold.finished(.matte), bevel: 0); s.ball(0.030, 0.20, a.top + 0.016, -0.17, c.second, sy: 0.6, seg: 8); traveler(s, 0.10, a.top + 0.006, -0.12, c.white, c.accent, 0.8)
        for x in [Float(-0.02), 0.26] { s.cyl(0.008, 0.25, x, 0.034, 0.31, c.wood, seg: 6) }; let cloth: [V3] = [V3(-0.05, 0.28, 0.33), V3(0.29, 0.28, 0.33), V3(0.24, 0.33, 0.13), V3(0.0, 0.33, 0.13)]; s.polygon(cloth, c.accent); s.polygon(cloth.reversed(), c.accent.shade(-0.15)); s.rod(V3(-0.05, 0.28, 0.33), V3(0.29, 0.28, 0.33), 0.005, c.wood)
        for i in 0..<4 { s.box(0.13, 0.085 * Float(4 - i), 0.055, 0.335, 0.034, 0.02 - Float(i) * 0.055 - 0.02, c.main.shade(-0.04), bevel: 0.004) }
        for (x, z, k) in [(Float(-0.30), Float(0.24), Float(1.1)), (-0.21, 0.28, 0.8), (-0.37, 0.16, 0.8)] { s.lathe([(0.018 * k, 0), (0.042 * k, 0.032 * k), (0.038 * k, 0.066 * k), (0.017 * k, 0.088 * k), (0.024 * k, 0.100 * k)], x, 0.034, z, k > 1 ? c.accent : c.main.shade(-0.2), seg: 13) }
        for (x, z, h) in [(Float(0.38), Float(-0.34), Float(0.24)), (0.32, -0.38, 0.14)] { s.cyl(0.030, h, x, 0.034, z, c.leaf, seg: 9); s.ball(0.030, x, 0.034 + h, z, c.leaf, seg: 9); s.ball(0.012, x, 0.066 + h, z, c.pink, seg: 6) }
    }

    private static func camelRest(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); drift(s, -0.34, -0.36, 0.10, 0.05)
        for (x, z) in [(Float(-0.38), Float(-0.34)), (0.12, -0.34), (-0.38, -0.02), (0.12, -0.02)] { s.cyl(0.013, z < -0.2 ? 0.46 : 0.38, x, 0.034, z, c.wood, seg: 7) }; s.at(-0.13, 0.425, -0.17, pitch: 0.24) { for i in 0..<12 { s.box(0.049, 0.018, 0.44, -0.27 + Float(i) * 0.049, 0, 0, dune.shade(i % 2 == 0 ? -0.22 : -0.12), bevel: 0.002) }; s.box(0.60, 0.012, 0.018, 0, -0.010, 0.16, c.wood, bevel: 0); s.box(0.60, 0.012, 0.018, 0, -0.010, -0.16, c.wood, bevel: 0) }
        camel(s, c, -0.16, 0.14, 0.15, 1.15, c.second); camel(s, c, 0.18, 0.34, 2.9, 0.95, c.main.shade(-0.1).mixed(c.water), kneel: true)
        s.box(0.34, 0.06, 0.10, -0.16, 0.034, -0.26, c.wood, bevel: 0.004); s.box(0.30, 0.006, 0.07, -0.16, 0.090, -0.26, c.water, bevel: 0); for (x, z) in [(Float(0.26), Float(-0.24)), (0.37, -0.20), (0.31, -0.32)] { s.at(x, 0.034, z, yaw: x * 4) { s.box(0.10, 0.07, 0.08, 0, 0, 0, IslePaint(0.90, 0.76, 0.40), bevel: 0.008); s.box(0.010, 0.072, 0.082, 0.02, 0, 0, c.accent, bevel: 0) } }; s.at(0.315, 0.104, -0.25, yaw: 0.7) { s.box(0.10, 0.07, 0.08, 0, 0, 0, IslePaint(0.90, 0.76, 0.40), bevel: 0.008) }
        traveler(s, 0.34, 0.034, 0.08, c.accent, c.white, 1.15); IsleScenery.palm(s, 0.30, 0.034, -0.08, 0.46, lean: V3(-0.02, 0, -0.01)); s.lathe([(0.018, 0), (0.040, 0.030), (0.036, 0.062), (0.016, 0.082), (0.022, 0.095)], -0.40, 0.034, 0.10, c.second, seg: 12); s.cyl(0.005, 0.20, -0.02, 0.034, 0.42, c.wood, seg: 4); s.cyl(0.005, 0.20, -0.40, 0.034, 0.42, c.wood, seg: 4); s.rod(V3(-0.40, 0.17, 0.42), V3(-0.02, 0.17, 0.42), 0.006, c.wood)
    }

    private static func spiceStall(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune.shade(-0.06)); s.box(0.74, 0.006, 0.40, 0, 0.034, 0.20, c.second.finished(.matte), bevel: 0); s.box(0.68, 0.008, 0.34, 0, 0.034, 0.20, c.accent, bevel: 0); for i in 0..<5 { s.at(-0.26 + Float(i) * 0.13, 0.036, 0.20, yaw: .pi / 4) { s.box(0.060, 0.007, 0.060, 0, 0, 0, c.second.finished(.matte), bevel: 0) } }
        let b = s.block(0.76, 0.40, 0.20, 0, 0.034, -0.32, IslePaint(0.87, 0.66, 0.44), bevel: 0.014); beams(s, b, 7, 0.34, c.wood); s.face(b) { for k in [Float(-0.24), 0, 0.24] { pointed(s, k, 0.10, 0.15, 0.20, c.main, IslePaint(0.42, 0.28, 0.24)); s.box(0.15, 0.008, 0.045, k, 0.16, 0.014, c.wood, bevel: 0); for j in 0..<3 { s.cyl(0.013, 0.034, k - 0.045 + Float(j) * 0.045, 0.168, 0.030, [c.second, c.accent, c.water, c.main][(j + Int(k * 10) + 4) % 4], seg: 8) } } }; s.windows(b, c, cols: 1, w: 0.08, h: 0.10, base: 0.14, .arch, sides: [.left, .right], frame: c.main); s.windows(b, c, cols: 3, w: 0.08, h: 0.10, base: 0.14, .arch, sides: [.back], frame: c.main)
        for x in [Float(-0.37), 0.37] { s.cyl(0.010, 0.38, x, 0.034, 0.16, c.wood, seg: 6) }; let n = 8; for i in 0..<n { let x0: Float = -0.40 + Float(i) * 0.1, x1 = x0 + 0.1, m: Float = 0.395, p = i % 2 == 0 ? c.main : c.second.finished(.matte), q = [V3(x0, 0.40, 0.17), V3(x1, 0.40, 0.17), V3(x1, m - 0.035, -0.03), V3(x0, m - 0.035, -0.03)], r = [V3(x0, m - 0.035, -0.03), V3(x1, m - 0.035, -0.03), V3(x1, 0.44, -0.22), V3(x0, 0.44, -0.22)]; for f in [q, r] { s.polygon(f, p); s.polygon(f.reversed(), p.shade(-0.15)) }; s.box(0.1, 0.045, 0.006, (x0 + x1) / 2, 0.357, 0.172, p, bevel: 0) }
        // 香料小山
        let spices = [IslePaint(0.93, 0.66, 0.16), IslePaint(0.80, 0.26, 0.16), IslePaint(0.50, 0.60, 0.24), IslePaint(0.62, 0.36, 0.20), IslePaint(0.92, 0.48, 0.18), IslePaint(0.58, 0.28, 0.48), IslePaint(0.95, 0.86, 0.66), IslePaint(0.36, 0.24, 0.20)]
        for r in 0..<2 { let y: Float = r == 0 ? 0.175 : 0.105, z: Float = r == 0 ? -0.10 : 0.06; s.box(0.72, y, 0.16, 0, 0.034, z, c.wood.shade(0.15), bevel: 0.003); for i in 0..<4 { let x: Float = -0.27 + Float(i) * 0.18; s.lathe([(0.055, 0), (0.072, 0.020), (0.070, 0.026)], x, 0.034 + y, z, c.cream.shade(-0.1), seg: 14); s.cone(0.066, 0.004, 0.095, x, 0.052 + y, z, spices[i + r * 4], seg: 14); if (i + r) % 2 == 0 { s.rod(V3(x + 0.02, 0.10 + y, z + 0.02), V3(x + 0.055, 0.145 + y, z + 0.03), 0.005, c.gold, seg: 4) } } }
        for x in [Float(-0.20), 0.0, 0.20] { s.cyl(0.002, 0.045, x, 0.318, 0.06, c.ink, seg: 3); s.onion(0.024, x, 0.270, 0.06, c.lit(c.second, day: 0.4), tip: c.gold) }
        for (x, p) in [(Float(-0.32), spices[1]), (-0.20, spices[0]), (0.24, spices[2])] { s.cyl(0.050, 0.07, x, 0.040, 0.34, c.cream.shade(-0.12), seg: 12); s.ring(0.050, 0.010, x, 0.110, 0.34, c.cream, flat: true, seg: 14); s.ball(0.044, x, 0.106, 0.34, p, sy: 0.55, seg: 11) }; traveler(s, 0.02, 0.040, 0.30, c.water, c.white, 1.1); traveler(s, 0.10, 0.034, -0.20, c.accent, c.second.finished(.matte), 1.7)
    }

    private static func nomadTent(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); drift(s, 0.33, -0.35, 0.13, 0.05); drift(s, -0.38, 0.36, 0.07, -0.02)
        // 尖頂大帳
        let n = 12, x: Float = -0.06, z: Float = -0.10
        for i in 0..<n { let a0 = Float(i) / Float(n) * 2 * .pi - .pi / 12 + .pi / 2, a1 = a0 + 2 * .pi / Float(n), p = i % 2 == 0 ? c.main : c.second; func v(_ a: Float, _ r: Float, _ y: Float) -> V3 { V3(x + cos(a) * r, y, z + sin(a) * r) }
            for (r0, y0, r1, y1) in [(Float(0.315), Float(0.225), Float(0.200), Float(0.34)), (0.200, 0.34, 0.085, 0.50), (0.085, 0.50, 0.012, 0.66)] { s.polygon([v(a1, r0, y0), v(a0, r0, y0), v(a0, r1, y1), v(a1, r1, y1)], p) }
            s.polygon([v(a0, 0.315, 0.225), v(a1, 0.315, 0.225), v(a1, 0.29, 0.220), v(a0, 0.29, 0.220)], p.shade(-0.2))
            let mid = (a0 + a1) / 2, flap = [v(a1, 0.316, 0.226), v(a0, 0.316, 0.226), v(a0, 0.318, 0.195), v(mid, 0.320, 0.165), v(a1, 0.318, 0.195)]; s.polygon(flap.reversed(), i % 2 == 0 ? c.second : c.main); s.polygon(flap, i % 2 == 0 ? c.second : c.main)
            if i != 0 { let w = [v(a1, 0.295, 0.034), v(a0, 0.295, 0.034), v(a0, 0.295, 0.225), v(a1, 0.295, 0.225)]; s.polygon(w, c.second.shade(-0.05)); s.polygon(w.reversed(), c.accent); s.polygon([v(a1, 0.297, 0.07), v(a0, 0.297, 0.07), v(a0, 0.297, 0.095), v(a1, 0.297, 0.095)], c.accent) } else { for (a, t) in [(a0, Float(0.30)), (a1, -0.30)] { let w = [v(a, 0.295, 0.225), v(a, 0.297, 0.034), v(a + t * 0.5, 0.315, 0.034)]; s.polygon(w, c.main); s.polygon(w.reversed(), c.main) } } }
        s.cyl(0.006, 0.12, x, 0.64, z, c.gold, seg: 6); s.ball(0.018, x, 0.765, z, c.gold, seg: 8); s.cyl(0.27, 0.006, x, 0.034, z, c.accent, seg: 20); s.ball(0.034, x, 0.075, z + 0.12, c.lit(c.bulb, day: 0.3), seg: 9); for (dx, p) in [(Float(-0.10), c.main), (0.10, c.gold.finished(.matte))] { s.ball(0.045, x + dx, 0.060, z + 0.06, p, sy: 0.55, seg: 9) }
        for a in [Float(0.35), 2.8, 3.9, 5.5] { s.rod(V3(x + cos(a) * 0.315, 0.225, z + sin(a) * 0.315), V3(x + cos(a) * 0.43, 0.036, z + sin(a) * 0.43 * 0.9), 0.003, c.cream, seg: 4) }
        // 地毯、營火、望遠鏡、茶壺
        s.at(0.0, 0.034, 0.31, yaw: 0.12) { s.box(0.30, 0.007, 0.19, 0, 0, 0, c.accent, bevel: 0); s.box(0.26, 0.009, 0.15, 0, 0, 0, c.main, bevel: 0); s.at(0, 0, 0, yaw: .pi / 4) { s.box(0.07, 0.011, 0.07, 0, 0, 0, c.second, bevel: 0) } }; traveler(s, -0.07, 0.042, 0.32, c.white, c.accent, 0.95); s.at(0.06, 0.044, 0.31) { s.cone(0.024, 0.014, 0.034, 0, 0, 0, c.gold, seg: 10); s.cone(0.014, 0.002, 0.018, 0, 0.034, 0, c.gold, seg: 8); s.rod(V3(0.018, 0.012, 0), V3(0.044, 0.036, 0), 0.004, c.gold, seg: 4) }
        s.ring(0.050, 0.016, 0.30, 0.040, 0.24, c.stone, flat: true, seg: 9); s.cone(0.030, 0.002, 0.09, 0.30, 0.044, 0.24, c.lit(IslePaint(1, 0.58, 0.20), day: 0.6), seg: 7); s.cone(0.016, 0.002, 0.055, 0.31, 0.046, 0.25, c.lit(IslePaint(1, 0.86, 0.40), day: 0.6), seg: 6); s.smoke(0.30, 0.20, 0.24)
        for i in 0..<3 { let a = Float(i) * 2.094 + 0.4; s.rod(V3(0.38, 0.16, 0.02), V3(0.38 + cos(a) * 0.045, 0.034, 0.02 + sin(a) * 0.045), 0.006, c.wood) }; s.rod(V3(0.35, 0.14, 0.03), V3(0.42, 0.22, 0.0), 0.017, c.gold, seg: 10); s.rod(V3(0.40, 0.198, 0.008), V3(0.43, 0.232, -0.004), 0.021, c.accent, seg: 10)
    }

    private static func caravan(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, dune)
        // 起伏沙丘
        for (x, z, r, t, sx) in [(Float(-0.95), Float(-0.34), Float(0.26), Float(0.06), Float(1.9)), (0.10, -0.38, 0.20, 0.03, 2.6), (1.02, -0.32, 0.28, 0.07, 1.6), (-0.30, 0.42, 0.10, -0.03, 2.6), (1.12, 0.42, 0.09, -0.02, 2.4)] { let zz = z < 0 ? max(z, -0.46 + r * 0.55) : min(z, 0.46 - r * 0.55); s.ball(r, x, 0.030, zz, dune.shade(t), sx: sx, sy: 0.55, sz: 0.55, from: 0.5, to: 1, seg: 18) }
        for i in 0..<22 { s.ball(0.013, -1.40 + Float(i) * 0.125, 0.034, 0.16 + Float(i % 2) * 0.055, dune.shade(-0.14), sy: 0.25, seg: 6) }
        let cloths = [c.second, c.accent, IslePaint(0.56, 0.38, 0.62)]
        for (i, x) in [Float(0.72), 0.02, -0.68].enumerated() { let z: Float = 0.06 + Float(i % 2) * 0.05; camel(s, c, x, z, 0.06 - Float(i) * 0.05, 1.5, cloths[i])
            if i == 1 { s.at(x - 0.015, 0.42, z) { s.box(0.17, 0.020, 0.15, 0, 0, 0, c.wood, bevel: 0.003); for (a, b) in [(Float(-0.075), Float(-0.065)), (0.075, -0.065), (-0.075, 0.065), (0.075, 0.065)] { s.cyl(0.005, 0.13, a, 0.02, b, c.gold, seg: 5) }; s.hip(0.21, 0.075, 0.19, 0, 0.15, 0, c.accent, topW: 0.02, topD: 0.02); s.ball(0.014, 0, 0.232, 0, c.gold, seg: 7); for k in [Float(-1), 1] { s.box(0.15, 0.05, 0.004, 0, 0.100, k * 0.070, c.cream, bevel: 0) } }; s.at(x - 0.015, 0.435, z) { traveler(s, 0, 0, 0, c.white, c.gold.finished(.matte), 0.8) } }
            else if i == 2 { for k in [Float(-1), 1] { s.at(x - 0.02, 0.24, z + k * 0.145) { s.box(0.16, 0.11, 0.070, 0, 0, 0, c.wood.shade(0.2), bevel: 0.010); s.box(0.018, 0.114, 0.074, -0.04, -0.001, 0, c.accent, bevel: 0); s.box(0.018, 0.114, 0.074, 0.04, -0.001, 0, c.accent, bevel: 0) } }; s.rod(V3(x - 0.10, 0.43, z), V3(x + 0.08, 0.43, z), 0.038, c.second, seg: 10) }
            else { s.at(x - 0.01, 0.425, z) { traveler(s, 0, 0, 0, c.accent, c.white, 1.1) } }
            if i > 0 { let px: Float = x + 0.34; s.rod(V3(px, 0.43, z), V3(px + 0.18, 0.28, z + 0.02), 0.003, c.cream, seg: 4) } }
        traveler(s, 1.20, 0.034, 0.16, c.second, c.white, 1.4); s.rod(V3(1.245, 0.034, 0.18), V3(1.225, 0.25, 0.17), 0.006, c.wood)
        for (x, z, h) in [(Float(-1.30), Float(0.24), Float(0.20)), (-1.22, 0.30, 0.11), (0.40, -0.40, 0.15)] { s.cyl(0.032, h, x, 0.034, z, c.leaf, seg: 9); s.ball(0.032, x, 0.034 + h, z, c.leaf, seg: 9); s.ball(0.013, x, 0.068 + h, z, c.pink, seg: 6) }; s.rod(V3(-1.30, 0.13, 0.24), V3(-1.37, 0.13, 0.24), 0.018, c.leaf); s.rod(V3(-1.37, 0.13, 0.24), V3(-1.37, 0.20, 0.24), 0.018, c.leaf); s.ball(0.018, -1.37, 0.20, 0.24, c.leaf, seg: 7)
        for (x, z, r) in [(Float(0.40), Float(0.34), Float(0.05)), (0.48, 0.38, 0.034), (-0.34, -0.38, 0.045)] { s.ball(r, x, 0.045, z, c.stone.mixed(dune), sy: 0.7, seg: 7) }
    }

    private static func windTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); drift(s, -0.36, 0.34, 0.09, 0.05)
        let a = s.block(0.66, 0.30, 0.46, 0.02, 0.034, -0.10, c.main, bevel: 0.012); s.face(a) { pointed(s, -0.14, 0, 0.14, 0.23, c.second, c.accent); for k in [Float(0.06), 0.22] { pointed(s, k, 0.09, 0.09, 0.13, c.second, c.window) } }; s.windows(a, c, cols: 2, w: 0.08, h: 0.11, base: 0.11, .arch, sides: [.right, .left, .back], frame: c.second); beams(s, a, 7, 0.255, c.accent); s.parapet(a, c.main.shade(0.1), floor: c.main.shade(-0.06), h: 0.045)
        let t = s.block(0.27, 0.56, 0.27, -0.12, a.top, -0.16, c.main.shade(0.04), bevel: 0.010)
        for side in IsleSide.allCases { s.face(t, side) { for k in [Float(-0.070), 0, 0.070] { pointed(s, k, 0.26, 0.046, 0.23, c.main.shade(0.18), c.ink.mixed(c.accent)); s.box(0.046, 0.008, 0.020, k, 0.34, 0, c.main.shade(0.18), bevel: 0) }; for k in [Float(-0.117), 0.117] { s.box(0.022, 0.56, 0.018, k, 0, 0, c.main.shade(0.14), bevel: 0) }; s.box(0.28, 0.022, 0.022, 0, 0.215, 0, c.second, bevel: 0); s.box(0.28, 0.022, 0.022, 0, 0.505, 0, c.second, bevel: 0) } }
        beams(s, t, 3, 0.115, c.accent); s.box(0.32, 0.025, 0.32, -0.12, t.top, -0.16, c.main.shade(0.18), bevel: 0.004); for (x, z) in [(Float(-0.255), Float(-0.295)), (0.015, -0.295), (-0.255, -0.025), (0.015, -0.025)] { s.cone(0.022, 0.006, 0.055, x, t.top + 0.024, z, c.main.shade(0.18), seg: 6) }; s.ball(0.10, 0.21, a.top + 0.005, -0.14, c.second.finished(.gloss), sy: 0.9, from: 0.5, to: 1, seg: 18); s.cyl(0.005, 0.06, 0.21, a.top + 0.09, -0.14, c.gold, seg: 5)
        s.roundPond(0.10, 0.24, 0.034, 0.30, rim: c.main.shade(0.1), water: c.water, h: 0.04); IsleScenery.palm(s, 0.36, 0.034, 0.20, 0.42, lean: V3(-0.03, 0, -0.01)); traveler(s, -0.02, 0.034, 0.30, c.second, c.white); for x in [Float(-0.26), -0.34] { s.lathe([(0.018, 0), (0.040, 0.030), (0.036, 0.062), (0.016, 0.082), (0.022, 0.095)], x, 0.034, 0.20, c.accent.shade(x < -0.3 ? 0.3 : 0), seg: 12) }
    }

    private static func sandSailer(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, dune); for (x, z, r) in [(Float(-0.70), Float(-0.24), Float(0.20)), (0.62, -0.26, 0.17), (0.0, 0.36, 0.10)] { s.ball(r, x, 0.030, z, dune.shade(0.05), sx: 1.35, sy: 0.35, sz: 0.9, from: 0.5, to: 1, seg: 18) }
        for z in [Float(-0.14), 0.22] { s.box(0.90, 0.003, 0.026, -0.50, 0.034, z, dune.shade(-0.14), bevel: 0) }
        s.at(0.06, 0, 0.04) {
            for z in [Float(-0.18), 0.18] { s.disc(0.115, 0.034, -0.34, 0.150, z - 0.017, c.wood, seg: 20); s.disc(0.088, 0.040, -0.34, 0.150, z - 0.020, dune.shade(-0.1), seg: 18); for i in 0..<4 { s.at(-0.34, 0.150, z, roll: Float(i) * .pi / 4) { s.box(0.014, 0.19, 0.044, 0, -0.095, 0, c.wood, bevel: 0) } }; s.disc(0.024, 0.052, -0.34, 0.150, z - 0.026, c.gold, seg: 10) }; s.disc(0.085, 0.034, 0.40, 0.120, -0.017, c.wood, seg: 18); s.disc(0.062, 0.040, 0.40, 0.120, -0.020, dune.shade(-0.1), seg: 16); s.disc(0.020, 0.050, 0.40, 0.120, -0.025, c.gold, seg: 10)
            s.rod(V3(-0.34, 0.15, -0.18), V3(-0.34, 0.15, 0.18), 0.012, c.iron); for z in [Float(-0.030), 0.030] { s.rod(V3(0.40, 0.12, z), V3(0.36, 0.25, z), 0.008, c.iron) }
            s.at(0, 0.165, 0) { s.hull(0.94, 0.25, 0.115, c.accent, deck: c.wood.shade(0.3), stern: 0.75, stripe: c.main) }
            s.cyl(0.015, 0.86, 0.06, 0.27, 0, c.wood, seg: 8); s.rod(V3(0.05, 0.35, 0), V3(-0.40, 0.36, 0.05), 0.009, c.wood)
            func sail(_ a: V3, _ b: V3, _ t: V3, _ belly: V3) { let n = 6; for i in 0..<n { let u0 = Float(i) / Float(n), u1 = Float(i + 1) / Float(n); func p(_ u: Float, _ side: Bool) -> V3 { let base = side ? b : a; return base + (t - base) * u }; func m(_ u: Float) -> V3 { (p(u, false) + p(u, true)) * 0.5 + belly * ((1 - u) * (0.35 + u) * 1.5) }; let tone = i % 2 == 0 ? c.main : c.second; for q in [[p(u0, false), m(u0), m(u1), p(u1, false)], [m(u0), p(u0, true), p(u1, true), m(u1)]] { s.polygon(q, tone); s.polygon(q.reversed(), tone.shade(-0.08)) } } }
            sail(V3(0.045, 0.37, 0), V3(-0.39, 0.38, 0.05), V3(0.05, 1.10, 0), V3(0, 0, 0.06)); sail(V3(0.44, 0.30, 0), V3(0.10, 0.37, 0.02), V3(0.065, 0.96, 0), V3(0, 0, 0.05)); let flag = [V3(0.06, 1.12, 0), V3(0.06, 1.06, 0), V3(-0.07, 1.09, 0.02)]; s.polygon(flag, c.second); s.polygon(flag.reversed(), c.second)
            for p in [V3(-0.42, 0.28, 0), V3(-0.10, 0.28, -0.11), V3(-0.10, 0.28, 0.11)] { s.rod(V3(0.06, 1.05, 0), p, 0.002, c.ink, seg: 3) }; s.at(-0.28, 0.275, 0.0) { traveler(s, 0, 0, 0, c.accent.shade(0.3), c.white, 1.05) }; s.box(0.09, 0.05, 0.10, -0.15, 0.275, 0, c.wood, bevel: 0.006); s.ring(0.045, 0.010, -0.42, 0.34, 0, c.wood, seg: 14) }
        IsleScenery.palm(s, 0.84, 0.034, -0.34, 0.46, lean: V3(-0.02, 0, 0)); for (x, z, h) in [(Float(-0.86), Float(0.34), Float(0.17)), (0.84, 0.36, 0.11)] { s.cyl(0.030, h, x, 0.034, z, c.leaf, seg: 9); s.ball(0.030, x, 0.034 + h, z, c.leaf, seg: 9); s.ball(0.012, x, 0.066 + h, z, c.pink, seg: 6) }
    }

    private static func sunDial(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, dune); s.cyl(0.45, 0.018, 0, 0.032, 0, c.main, seg: 36); s.ring(0.43, 0.010, 0, 0.050, 0, c.second, flat: true, seg: 40); s.cyl(0.36, 0.004, 0, 0.050, 0, c.second.shade(-0.1), seg: 32); s.cyl(0.34, 0.006, 0, 0.050, 0, c.cream, seg: 32); s.cyl(0.20, 0.008, 0, 0.050, 0, c.main.shade(-0.06), seg: 28)
        for i in 0..<24 { s.at(0, 0.052, 0, yaw: Float(i) / 24 * 2 * .pi) { s.box(i % 2 == 0 ? 0.020 : 0.008, 0.006, i % 6 == 0 ? 0.11 : 0.06, 0, 0, 0.285, i % 6 == 0 ? c.accent.finished(.matte) : c.second, bevel: 0) } }; for i in 0..<8 { s.at(0, 0.052, 0, yaw: Float(i) / 8 * 2 * .pi) { let r = [V3(-0.030, 0.008, 0.06), V3(0.030, 0.008, 0.06), V3(0, 0.008, 0.19)]; s.polygon(r.reversed(), i % 2 == 0 ? c.second : c.accent.finished(.matte)); s.polygon(r, i % 2 == 0 ? c.second : c.accent.finished(.matte)) } }
        // 方尖碑指針
        s.box(0.19, 0.055, 0.19, 0, 0.055, 0, c.main.shade(-0.1), bevel: 0.006); s.box(0.14, 0.035, 0.14, 0, 0.108, 0, c.main.shade(0.1), bevel: 0.004); s.hip(0.105, 0.60, 0.105, 0, 0.14, 0, c.main, topW: 0.068, topD: 0.068); s.hip(0.070, 0.085, 0.070, 0, 0.74, 0, c.accent, topW: 0.001, topD: 0.001)
        for side in IsleSide.allCases { s.at(0, 0, 0, yaw: side.yaw) { for k in 0..<6 { let y: Float = 0.19 + Float(k) * 0.085, d: Float = 0.0535 - (y - 0.14) / 0.60 * 0.0185; s.at(0, y, d) { switch k % 3 { case 0: s.disc(0.014, 0.004, 0, 0.020, -0.002, c.second, seg: 10); s.box(0.034, 0.005, 0.004, 0, -0.005, 0, c.second, bevel: 0); case 1: for j in 0..<3 { s.box(0.032, 0.005, 0.004, 0, Float(j) * 0.014, 0, c.second, bevel: 0) }; default: s.box(0.006, 0.040, 0.004, -0.010, 0, 0, c.second, bevel: 0); s.ball(0.008, 0.010, 0.030, 0, c.second, sz: 0.3, seg: 6) } } } } }
        for (x, z) in [(Float(-0.40), Float(-0.40)), (0.40, -0.40), (-0.40, 0.40), (0.40, 0.40)] { s.box(0.085, 0.07, 0.085, x, 0.034, z, c.main.shade(-0.06), bevel: 0.005); s.cone(0.026, 0.040, 0.030, x, 0.10, z, c.gold, seg: 10); s.cone(0.028, 0.003, 0.070, x, 0.126, z, c.lit(IslePaint(1, 0.62, 0.22), day: 0.5), seg: 7) }; traveler(s, 0.24, 0.056, 0.14, c.second, c.white, 1.1); traveler(s, -0.10, 0.056, 0.30, c.vermilion, c.cream, 1.0)
    }

    private static func pyramid(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, dune); drift(s, 0.72, -0.76, 0.17, 0.05); drift(s, -0.80, 0.30, 0.12, 0.04)
        let n = 15, base: Float = 1.34, z: Float = -0.20, step: Float = 0.056
        for i in 0..<n { let t = Float(i) / Float(n), w = base * (1 - t) ; let gold = i >= n - 4; s.box(w, step + 0.002, w, 0, 0.034 + Float(i) * step, z, gold ? c.second.finished(.metal) : c.main.shade((IsleScenery.noise(i, 3) - 0.5) * 0.10), bevel: 0.005); if !gold { for side in IsleSide.allCases { s.at(0, 0, z, yaw: side.yaw) { let m = Int(w / 0.15); if m > 1 { for k in 1..<m { s.box(0.005, step * 0.84, 0.003, w * (Float(k) / Float(m) - 0.5) + (i % 2 == 0 ? 0.03 : -0.02), 0.038 + Float(i) * step, w / 2 + 0.0005, c.main.shade(-0.18), bevel: 0) } } } } } }
        s.cone(0.012, 0.001, 0.05, 0, 0.034 + Float(n) * step, z, c.lit(c.second, day: 0.4), seg: 4)
        // 入口與階梯
        let front = z + base / 2
        s.box(0.42, 0.24, 0.20, 0, 0.034, front - 0.04, c.main.shade(0.12), bevel: 0.006); s.box(0.47, 0.035, 0.24, 0, 0.272, front - 0.04, c.second.finished(.matte), bevel: 0.004); s.at(0, 0.034, front + 0.060) { s.box(0.18, 0.19, 0.008, 0, 0, 0, c.accent, bevel: 0); s.box(0.14, 0.17, 0.012, 0, 0, 0, c.ink, bevel: 0); s.disc(0.026, 0.012, 0, 0.212, 0, c.gold, seg: 14); for k in [Float(-1), 1] { s.box(0.075, 0.014, 0.008, k * 0.060, 0.206, 0, c.accent, bevel: 0); s.cyl(0.024, 0.20, k * 0.155, 0, 0.018, c.accent.shade(0.15), seg: 10); s.cyl(0.030, 0.018, k * 0.155, 0.195, 0.018, c.gold, seg: 10) } }
        // 獅身人面像
        s.at(-0.50, 0.034, 0.74, yaw: .pi / 2) { s.box(0.20, 0.035, 0.58, 0, 0, 0, c.main.shade(-0.12), bevel: 0.006); let p = c.main.shade(0.04); s.box(0.15, 0.10, 0.34, 0, 0.035, -0.09, p, bevel: 0.030); for k in [Float(-0.050), 0.050] { s.box(0.040, 0.042, 0.22, k, 0.035, 0.155, p, bevel: 0.012) }; s.box(0.11, 0.14, 0.10, 0, 0.035, 0.055, p, bevel: 0.024); s.box(0.076, 0.080, 0.070, 0, 0.175, 0.075, p.shade(0.08), bevel: 0.016); s.prism([(0.020, 0.150), (0.100, 0.150), (0.098, 0.245), (0.088, 0.262), (0.040, 0.262), (0.026, 0.240)], from: 0.036, to: 0.064, c.accent); s.prism([(0.020, 0.150), (0.100, 0.150), (0.098, 0.245), (0.088, 0.262), (0.040, 0.262), (0.026, 0.240)], from: -0.064, to: -0.036, c.accent); s.box(0.090, 0.022, 0.074, 0, 0.246, 0.068, c.second.finished(.matte), bevel: 0.005); for e in [Float(-0.016), 0.016] { s.ball(0.005, e, 0.222, 0.111, c.ink, seg: 4) } }
        for i in 0..<6 { s.box(0.13, 0.004, 0.055, Float(i % 2) * 0.01, 0.034, 0.60 + Float(i) * 0.066, c.main.shade(-0.06), bevel: 0) }; for k in [Float(-1), 1] { s.hip(0.085, 0.42, 0.085, k * 0.24, 0.034, 0.62, c.main.shade(0.06), topW: 0.055, topD: 0.055); s.hip(0.057, 0.060, 0.057, k * 0.24, 0.454, 0.62, c.gold, topW: 0.001, topD: 0.001) }
        camel(s, c, 0.56, 0.74, 2.9, 0.95, c.vermilion); traveler(s, 0.38, 0.034, 0.84, c.white, c.accent, 1.05); IsleScenery.palm(s, 0.76, 0.034, 0.58, 0.54, lean: V3(-0.02, 0, 0.02)); IsleScenery.palm(s, -0.84, 0.034, 0.48, 0.52, lean: V3(0.03, 0, 0))
    }

    private static func roseCity(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, dune.mixed(c.main))
        // 岩壁
        let rock = c.main
        for (x, w, h, d, t) in [(Float(-0.80), Float(0.34), Float(0.72), Float(0.56), Float(-0.10)), (-0.56, 0.26, 0.94, 0.50, 0.02), (0.56, 0.26, 1.00, 0.50, -0.03), (0.80, 0.34, 0.80, 0.58, 0.06), (0.0, 0.98, 1.06, 0.34, -0.06)] { s.at(x, 0.034, -0.48 + d / 2) { s.box(w, h * 0.45, d, 0, 0, 0, rock.shade(t - 0.08), bevel: 0.040); s.box(w * 0.97, h * 0.30, d * 0.95, 0, h * 0.44, -0.006, rock.shade(t + 0.06), bevel: 0.036); s.box(w * 0.90, h * 0.27, d * 0.84, 0, h * 0.73, -0.02, rock.shade(t), bevel: 0.040) } }
        // 立面
        let f = s.block(0.84, 0.50, 0.14, 0, 0.034, -0.10, c.main.shade(0.16), bevel: 0.006), y = f.top
        s.face(f) { s.box(0.17, 0.30, 0.014, 0, 0, 0, c.second, bevel: 0); s.box(0.13, 0.28, 0.018, 0, 0, 0, c.ink, bevel: 0); for x in [Float(-0.25), 0.25] { s.box(0.11, 0.17, 0.014, x, 0.12, 0, c.second, bevel: 0); s.ball(0.022, x, 0.24, 0.012, c.main.shade(0.3), sz: 0.6, seg: 8); s.cone(0.034, 0.020, 0.10, x, 0.125, 0.014, c.main.shade(0.3), seg: 8) } }
        for x in [Float(-0.36), -0.155, 0.155, 0.36] { s.cyl(0.032, 0.42, x, 0.064, 0.025, c.main.shade(0.26), seg: 12); s.box(0.080, 0.030, 0.080, x, 0.034, 0.025, c.main.shade(0.1), bevel: 0.003); s.cone(0.032, 0.046, 0.035, x, 0.480, 0.025, c.accent.finished(.matte), seg: 10) }; s.box(0.88, 0.050, 0.20, 0, y - 0.015, -0.03, c.main.shade(0.22), bevel: 0.004); s.at(0, y + 0.035, -0.03) { let g = [V3(-0.22, 0, 0.10), V3(0.22, 0, 0.10), V3(0, 0.10, 0.10)]; s.polygon(g, c.main.shade(0.05)); for k in [Float(-1), 1] { let q = [V3(k * 0.23, 0, 0.11), V3(0, 0.112, 0.11), V3(0, 0.112, -0.08), V3(k * 0.23, 0, -0.08)]; s.polygon(k > 0 ? q : q.reversed(), c.main.shade(0.25)); s.rod(V3(k * 0.225, 0.004, 0.10), V3(0, 0.110, 0.10), 0.010, c.main.shade(0.3), seg: 4) } }
        // 上層圓亭
        s.box(0.84, 0.030, 0.16, 0, y + 0.034, -0.07, c.main.shade(0.18), bevel: 0.003); s.cyl(0.125, 0.24, 0, y + 0.12, -0.10, c.main.shade(0.14), seg: 18); for i in 0..<7 { let a = Float(i) / 6 * .pi; s.cyl(0.016, 0.22, cos(a) * 0.128, y + 0.12, -0.10 + sin(a) * 0.128, c.main.shade(0.28), seg: 8) }; s.cyl(0.155, 0.026, 0, y + 0.35, -0.10, c.main.shade(0.22), seg: 20); s.cone(0.145, 0.022, 0.12, 0, y + 0.376, -0.10, c.main.shade(0.08), seg: 20); s.lathe([(0.020, 0), (0.038, 0.030), (0.030, 0.060), (0.014, 0.075), (0.020, 0.090)], 0, y + 0.490, -0.10, c.accent, seg: 12)
        for side in [Float(-1), 1] { let b = s.block(0.20, 0.24, 0.15, side * 0.31, y + 0.06, -0.10, c.main.shade(0.14), bevel: 0.004); s.face(b) { s.window(c, 0, 0.05, 0.060, 0.10, .arch, frame: c.main.shade(0.3)) }; for k in [Float(-0.080), 0.080] { s.cyl(0.015, 0.23, side * 0.31 + k, y + 0.06, -0.018, c.main.shade(0.28), seg: 8) }; s.box(0.23, 0.026, 0.19, side * 0.31, b.top - 0.004, -0.09, c.main.shade(0.22), bevel: 0.003); s.prism([(-0.17, b.top + 0.02), (0.0, b.top + 0.02), (-0.085, b.top + 0.09)], from: side * 0.31 - 0.10, to: side * 0.31 + 0.10, c.main.shade(0.08)) }
        s.steps(0, 0.30, 0.50, 0.03, 2, c.main.shade(0.12), run: 0.055, y: 0.034)
        camel(s, c, -0.60, 0.28, 0.2, 1.0, c.second.mixed(c.water)); traveler(s, 0.20, 0.034, 0.34, c.white, c.accent.finished(.matte), 1.05); traveler(s, -0.16, 0.034, 0.40, IslePaint(0.30, 0.52, 0.60), c.white, 1.05); for (x, z, r) in [(Float(0.72), Float(0.28), Float(0.07)), (0.82, 0.36, 0.045), (-0.88, 0.36, 0.05)] { s.ball(r, x, 0.045, z, rock.shade(-0.06), sy: 0.75, seg: 8) }; for (x, h) in [(Float(0.56), Float(0.17)), (0.50, 0.10)] { s.cyl(0.026, h, x, 0.034, 0.34, c.leaf, seg: 8); s.ball(0.026, x, 0.034 + h, 0.34, c.leaf, seg: 8) }
    }

    private static func moonPalace(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.block, dune); s.box(2.72, 0.045, 1.02, 0, 0.034, -0.40, c.main.shade(-0.08), bevel: 0.006); let y: Float = 0.079, dome = c.second.finished(.gloss)
        // 泉池
        s.box(1.50, 0.030, 0.46, 0, 0.034, 0.56, c.main, bevel: 0.006); s.box(1.40, 0.010, 0.36, 0, 0.056, 0.56, c.water.finished(.gloss), bevel: 0); for i in 0..<5 { let x: Float = -0.52 + Float(i) * 0.26; s.cyl(0.018, 0.020, x, 0.060, 0.56, c.accent, seg: 8); s.cone(0.006, 0.014, 0.085, x, 0.078, 0.56, c.water.shade(0.5), seg: 6); s.ball(0.020, x, 0.165, 0.56, c.water.shade(0.6), sy: 0.6, seg: 7) }
        // 中央大殿
        let mid = s.block(0.86, 0.50, 0.66, 0, y, -0.42, c.main), gate = s.block(0.44, 0.62, 0.16, 0, y, -0.02, c.main.shade(0.12)); s.face(gate) { s.box(0.38, 0.55, 0.008, 0, 0.02, 0, c.second, bevel: 0); pointed(s, 0, 0, 0.27, 0.46, c.accent.finished(.matte), c.ink.mixed(c.second), out: 0.018); pointed(s, 0, 0, 0.13, 0.25, c.accent.finished(.matte), c.darkWood, out: 0.028); for k in [Float(-0.165), 0.165] { for r in 0..<4 { s.at(k, 0.10 + Float(r) * 0.12, 0.004, roll: .pi / 4) { s.box(0.022, 0.022, 0.006, 0, -0.011, 0, c.accent.finished(.matte), bevel: 0) } } } }; s.box(0.48, 0.030, 0.20, 0, gate.top, -0.02, c.accent.finished(.matte), bevel: 0.003)
        s.windows(mid, c, cols: 3, w: 0.11, h: 0.22, base: 0.15, .arch, sides: [.left, .right, .back], frame: c.second); s.face(mid) { for k in [Float(-0.33), 0.33] { s.window(c, k, 0.15, 0.10, 0.22, .arch, frame: c.second) } }; s.box(0.92, 0.030, 0.72, 0, mid.top, -0.42, c.main.shade(0.16), bevel: 0.004)
        s.cyl(0.28, 0.13, 0, mid.top + 0.028, -0.42, c.main.shade(0.08), seg: 28); for i in 0..<14 { s.at(0, mid.top + 0.045, -0.42, yaw: Float(i) / 14 * 2 * .pi) { s.at(0, 0, 0.277) { s.window(c, 0, 0, 0.055, 0.08, .arch, frame: c.accent) } } }; s.cyl(0.295, 0.020, 0, mid.top + 0.155, -0.42, c.accent.finished(.matte), seg: 28); s.onion(0.27, 0, mid.top + 0.17, -0.42, dome, tip: c.gold, seg: 28)
        // 兩翼拱廊與小圓頂
        for side in [Float(-1), 1] {
            let wing = s.block(0.62, 0.30, 0.46, side * 0.74, y, -0.46, c.main); s.face(wing) { for k in [Float(-0.20), 0, 0.20] { pointed(s, k, 0, 0.135, 0.23, c.second, c.ink.mixed(c.main)); s.box(0.018, 0.11, 0.022, k + 0.100, 0, 0, c.main.shade(0.16), bevel: 0) } }; s.windows(wing, c, cols: 3, w: 0.08, h: 0.13, base: 0.09, .arch, sides: [.back], frame: c.second); s.parapet(wing, c.main.shade(0.14), floor: c.main.shade(-0.06), h: 0.030); for i in 0..<9 { s.cone(0.020, 0.004, 0.045, side * 0.74 - 0.28 + Float(i) * 0.07, wing.top + 0.028, -0.236, c.second, seg: 4) }; s.cyl(0.125, 0.045, side * 0.74, wing.top + 0.005, -0.46, c.main.shade(0.1), seg: 20); s.onion(0.115, side * 0.74, wing.top + 0.050, -0.46, dome, tip: c.gold, seg: 20)
            // 四座宣禮塔
            for (x, z, h) in [(side * 1.20, Float(-0.74), Float(0.94)), (side * 1.20, -0.10, 0.94)] { s.cyl(0.085, 0.09, x, y, z, c.main.shade(-0.06), seg: 8); s.lathe([(0.066, 0), (0.052, h - 0.2)], x, y + 0.085, z, c.main.shade(0.06), seg: 16); for k in 0..<4 { s.cyl(0.0645 - Float(k) * 0.003, 0.016, x, y + 0.19 + Float(k) * 0.13, z, c.second, seg: 16) }; s.cone(0.052, 0.086, 0.030, x, y + h - 0.125, z, c.accent.finished(.matte), seg: 16); s.ring(0.082, 0.005, x, y + h - 0.060, z, c.second, flat: true, seg: 18); for i in 0..<8 { let a = Float(i) * .pi / 4; s.cyl(0.004, 0.035, x + cos(a) * 0.082, y + h - 0.096, z + sin(a) * 0.082, c.second, seg: 4); s.cyl(0.008, 0.12, x + cos(a) * 0.042, y + h - 0.096, z + sin(a) * 0.042, c.main.shade(0.1), seg: 5) }; s.cyl(0.030, 0.12, x, y + h - 0.096, z, c.lit(c.lantern, day: 0.1), seg: 10); s.cyl(0.062, 0.014, x, y + h + 0.022, z, c.accent.finished(.matte), seg: 16); s.onion(0.052, x, y + h + 0.035, z, dome, tip: c.gold, seg: 14) }
            IsleScenery.palm(s, side * 0.96, 0.034, 0.56, 0.68, lean: V3(-side * 0.03, 0, 0.02)); IsleScenery.palm(s, side * 1.24, 0.034, 0.74, 0.54, lean: V3(side * 0.01, 0, 0)); for z in [Float(0.30), 0.82] { s.bush(c, side * 0.84, 0.034, z, 0.050, flower: c.pink) }; s.at(side * 1.18, 0.034, 0.30) { s.box(0.10, 0.05, 0.10, 0, 0, 0, c.main, bevel: 0.005); s.onion(0.040, 0, 0.055, 0, c.lit(c.accent, day: 0.3), tip: c.gold, seg: 12) } }
        s.steps(0, 0.12, 0.46, 0.045, 2, c.main.shade(-0.04), run: 0.060, y: 0.034); traveler(s, -0.22, 0.034, 0.27, c.vermilion, c.white, 1.05); traveler(s, 0.30, 0.034, 0.28, c.second, c.white, 1.05); traveler(s, 0.10, 0.034, 0.86, c.accent.finished(.matte), c.white, 1.05)
    }
}
