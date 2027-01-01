import Foundation

/// 浮世花見：天守、庭園與花下的茶席。
extension IsleSeriesArt {
    static let hanami: [IsleSeriesArt] = [
        IsleSeriesArt(.hanami, "blossom_keep", "花見天守", .ed4Wonder, .square, "#FBF7EF", "#4B6B78", "#F6C453", "白牆層層疊上天空，滿城櫻花都向它低頭", blossomKeep),
        IsleSeriesArt(.hanami, "drum_bridge", "太鼓橋", .ed1Common, .duo, "#D1382C", "#F1E3D3", "#F9A8D4", "走到橋頂那一刻，兩邊都是春天", drumBridge),
        IsleSeriesArt(.hanami, "parasol_tea", "和傘茶席", .ed1Common, .single, "#D1382C", "#FDF6E9", "#F9A8D4", "一把紅傘、一碗抹茶，剛好一場專注", parasolTea),
        IsleSeriesArt(.hanami, "bamboo_path", "竹林小徑", .ed1Common, .trio, "#9BB56B", "#C9B48A", "#FDE68A", "風一來，整條路都在說悄悄話", bambooPath),
        IsleSeriesArt(.hanami, "zen_garden", "枯山水", .ed2Craft, .square, "#EDE6D6", "#6B7280", "#4C9F70", "沒有水的海，最適合放空", zenGarden),
    ]

    private static func blossomKeep(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.grass.shade(-0.04), h: 0.03)
        // 石垣：往上內收
        s.hip(1.36, 0.30, 1.30, 0, 0.03, -0.16, c.stone.shade(-0.10), topW: 0.86, topD: 0.86)
        for i in 0..<9 {
            let x: Float = -0.54 + Float(i) * 0.135
            s.at(x, 0.05 + Float(i % 3) * 0.075, 0.484 - Float(i % 3) * 0.022, pitch: -0.30) { s.box(0.10, 0.05, 0.02, 0, 0, 0, c.stone.shade(i % 2 == 0 ? 0.06 : -0.20), bevel: 0.006) }
        }
        let z: Float = -0.16
        let first = s.block(0.98, 0.24, 0.90, 0, 0.33, z, c.main)
        s.windows(first, c, cols: 5, w: 0.10, h: 0.09, base: 0.09, .shoji, skip: [2], frame: c.darkWood)
        s.face(first) { s.slidingDoor(c, 0, 0.16, 0.19) }
        s.curvedRoof(1.22, 1.14, 0.17, 0, first.top, z, c.second, lift: 0.05, ridge: 0.55)
        let second = s.block(0.70, 0.22, 0.62, 0, first.top + 0.10, z, c.main)
        s.windows(second, c, cols: 3, w: 0.10, h: 0.08, base: 0.10, .shoji, frame: c.darkWood)
        s.curvedRoof(0.94, 0.86, 0.15, 0, second.top, z, c.second, lift: 0.05, ridge: 0.5)
        let third = s.block(0.46, 0.20, 0.38, 0, second.top + 0.09, z, c.main)
        s.windows(third, c, cols: 2, w: 0.10, h: 0.08, base: 0.09, .shoji, frame: c.darkWood)
        s.curvedRoof(0.70, 0.62, 0.22, 0, third.top, z, c.second, lift: 0.06, ridge: 0.55)
        for side in [Float(-1), 1] {
            s.at(side * 0.17, third.top + 0.235, z, roll: side * -0.35) { s.cone(0.024, 0.006, 0.09, 0, 0, 0, c.gold, seg: 8) }
        }
        // 正面千鳥破風
        s.at(0, first.top + 0.055, z + 0.46) { s.gable(0.30, 0.12, 0.16, 0, 0, 0, c.second.shade(0.08), wall: c.main, alongZ: true) }
        s.steps(0, 0.49, 0.26, 0.30, 5, c.stone.shade(0.05), run: 0.06, y: 0.03)
        s.tree(c, -0.66, 0.03, 0.66, 1.15, c.pink)
        s.tree(c, 0.68, 0.03, 0.62, 1.0, c.pink.shade(0.15))
        s.tree(c, 0.80, 0.03, -0.72, 0.9, c.pink)
        s.tree(c, -0.80, 0.03, -0.74, 0.9, c.pink.shade(0.1))
        for side in [Float(-1), 1] { s.banner(side * 0.30, 0.03, 0.80, c.vermilion, c.white, h: 0.34) }
    }

    private static func drumBridge(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.duo, c.grass, h: 0.02)
        s.pond(1.46, 0.60, 0, 0.018, 0, rim: c.stone, water: c.water)
        let red = c.main
        let count = 15, r: Float = 0.62
        func spot(_ i: Int) -> V3 {
            let a = Float.pi * (0.20 + 0.60 * Float(i) / Float(count))
            return V3(-cos(a) * r * 1.14, sin(a) * r - 0.33, 0)
        }
        for i in 0..<count {
            let p = spot(i), q = spot(i + 1), m = (p + q) * 0.5
            s.at(m.x, m.y, 0, roll: atan2(q.y - p.y, q.x - p.x)) {
                s.box(0.094, 0.024, 0.34, 0, 0, 0, c.wood.shade(i % 2 == 0 ? 0.12 : 0), bevel: 0.003)
                for side in [Float(-1), 1] { s.box(0.104, 0.046, 0.030, 0, -0.016, side * 0.178, red, bevel: 0) }
            }
        }
        for side in [Float(-1), 1] {
            var last: V3?
            for i in stride(from: 0, through: count, by: 3) {
                let p = spot(i) + V3(0, 0, side * 0.178)
                s.cyl(0.013, 0.15, p.x, p.y, p.z, red, seg: 7)
                s.ball(0.019, p.x, p.y + 0.155, p.z, c.gold, seg: 7)
                let top = p + V3(0, 0.12, 0)
                if let last { s.rod(last, top, 0.010, red, seg: 6) }
                last = top
            }
        }
        for (x, z) in [(Float(-0.30), Float(0.22)), (0.34, 0.20), (0.10, -0.23), (-0.44, -0.20)] { s.cyl(0.040, 0.005, x, 0.053, z, c.leaf, seg: 9) }
        s.ball(0.016, -0.30, 0.068, 0.22, c.pink, sy: 0.7, seg: 6)
        s.ball(0.016, 0.34, 0.068, 0.20, c.pink, sy: 0.7, seg: 6)
        s.tree(c, -0.80, 0.02, -0.34, 0.85, c.accent)
        s.bush(c, 0.84, 0.02, 0.34, 0.06, flower: c.pink)
        s.box(0.06, 0.11, 0.06, 0.84, 0.02, -0.34, c.stone)
        s.box(0.08, 0.05, 0.08, 0.84, 0.13, -0.34, c.paper)
        s.hip(0.13, 0.05, 0.13, 0.84, 0.18, -0.34, c.stone.shade(-0.15), topW: 0.1, topD: 0.1)
    }

    private static func parasolTea(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass, h: 0.025)
        s.box(0.58, 0.05, 0.36, 0.04, 0.09, 0.06, c.main, bevel: 0.006)
        for x in [Float(-0.20), 0.28] { for z in [Float(-0.07), 0.19] { s.box(0.035, 0.066, 0.035, x, 0.025, z, c.darkWood, bevel: 0) } }
        s.cyl(0.014, 0.66, -0.06, 0.025, -0.18, c.darkWood, seg: 7)
        s.parasol(-0.06, 0.58, -0.18 + 0.02, 0.25, 0.13, c.main, c.main.shade(0.12), seg: 14)
        s.ring(0.125, 0.006, -0.06, 0.650, -0.16, c.white, flat: true, seg: 20)
        for (x, z) in [(Float(-0.10), Float(0.10)), (0.14, 0.12)] {
            s.cone(0.018, 0.028, 0.030, x, 0.14, z, c.ink, seg: 9)
            s.cyl(0.024, 0.003, x, 0.169, z, IslePaint(0.52, 0.72, 0.30), seg: 9)
        }
        s.box(0.09, 0.008, 0.07, 0.02, 0.14, 0.13, c.darkWood, bevel: 0)
        for (i, paint) in [c.pink, c.white, IslePaint(0.60, 0.78, 0.45)].enumerated() { s.ball(0.014, -0.006 + Float(i) * 0.026, 0.160, 0.13, paint, seg: 7) }
        s.tree(c, 0.32, 0.025, -0.30, 0.95, c.accent)
        s.cyl(0.05, 0.05, -0.36, 0.025, 0.28, c.darkStone, seg: 9)
        s.cyl(0.036, 0.008, -0.36, 0.072, 0.28, c.water, seg: 9)
        s.rod(V3(-0.43, 0.14, 0.18), V3(-0.37, 0.10, 0.27), 0.009, IslePaint(0.60, 0.74, 0.38))
        s.cyl(0.011, 0.12, -0.43, 0.025, 0.18, IslePaint(0.60, 0.74, 0.38), seg: 6)
        for i in 0..<3 { s.cyl(0.042, 0.010, -0.16 + Float(i) * 0.12, 0.025, 0.36, c.stone, seg: 8) }
    }

    private static func bambooPath(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.grass.shade(-0.08), h: 0.025)
        for i in 0..<11 {
            let x: Float = -1.28 + Float(i) * 0.256
            s.box(0.22, 0.014, 0.24, x, 0.025, 0.05 * sin(Float(i)), c.stone.shade(i % 2 == 0 ? 0.08 : -0.02), bevel: 0.005)
        }
        for i in 0..<14 {
            let x: Float = -1.34 + Float(i) * 0.205
            s.bamboo(x, 0.02, -0.28 - Float(i % 3) * 0.055, 0.86 + 0.20 * IsleScenery.noise(i, 4), lean: (IsleScenery.noise(i, 5) - 0.5) * 0.07)
        }
        for i in 0..<5 {
            let x: Float = -1.22 + Float(i) * 0.61
            s.bamboo(x, 0.02, 0.36, 0.46 + 0.12 * IsleScenery.noise(i, 8), lean: 0.04)
        }
        // 竹籬
        for z in [Float(-0.19), 0.24] {
            for i in 0...18 { s.cyl(0.009, 0.11, -1.35 + Float(i) * 0.15, 0.025, z, c.second, seg: 5) }
            for y in [Float(0.06), 0.105] { s.rod(V3(-1.38, y, z), V3(1.38, y, z), 0.007, c.second.shade(-0.15), seg: 5) }
        }
        for x in [Float(-0.92), 0.0, 0.92] {
            s.cyl(0.012, 0.15, x, 0.025, 0.19, c.darkWood, seg: 6)
            s.box(0.055, 0.060, 0.055, x, 0.170, 0.19, c.paper, bevel: 0.004)
            s.hip(0.08, 0.03, 0.08, x, 0.230, 0.19, c.darkWood, topW: 0.1, topD: 0.1)
        }
    }

    private static func zenGarden(_ s: IsleSculptor, _ c: IslePalette) {
        s.box(1.92, 0.05, 1.92, 0, 0, 0, c.stone.shade(-0.14))
        s.box(1.76, 0.014, 1.76, 0, 0.05, 0, c.main, bevel: 0)
        for i in 0..<13 { s.box(1.70, 0.008, 0.022, 0, 0.064, 0.80 - Float(i) * 0.095, c.main.shade(-0.09), bevel: 0) }
        let rocks: [(Float, Float, Float)] = [(-0.38, 0.28, 0.16), (0.42, 0.40, 0.11), (0.10, -0.18, 0.13)]
        for (x, z, r) in rocks {
            for k in 0..<3 { s.cyl(r * 1.35 + 0.05 * Float(3 - k), 0.011 + Float(k) * 0.003, x, 0.0635, z, c.main.shade(k % 2 == 0 ? -0.10 : 0.04), seg: 24) }
            s.cyl(r * 1.1, 0.030, x, 0.064, z, IslePaint(0.46, 0.62, 0.36), seg: 16)
            s.ball(r, x, 0.07 + r * 0.35, z, c.second, sx: 0.82, sy: 1.1, sz: 0.72, seg: 7)
            s.ball(r * 0.5, x + r * 0.72, 0.07 + r * 0.14, z + r * 0.28, c.second.shade(0.14), sy: 0.8, seg: 6)
        }
        // 後方土牆與瓦頂
        for (x, z, w, d) in [(Float(0), Float(-0.90), Float(1.90), Float(0.07)), (-0.90, 0.02, 0.07, 1.77)] {
            s.box(w, 0.24, d, x, 0.05, z, IslePaint(0.90, 0.80, 0.62), bevel: 0.004)
            s.box(w + 0.02, 0.022, d + 0.08, x, 0.29, z, c.slate, bevel: 0.004)
            s.hip(w + 0.005, 0.045, d + 0.06, x, 0.312, z, c.slate.shade(0.08), topW: w > d ? 0.97 : 0.3, topD: w > d ? 0.3 : 0.97)
        }
        // 緣側
        s.box(0.60, 0.07, 0.30, 0.56, 0.05, -0.70, c.wood.shade(0.12), bevel: 0.006)
        for i in 0..<5 { s.box(0.60, 0.006, 0.006, 0.56, 0.12, -0.82 + Float(i) * 0.06, c.wood.shade(-0.2), bevel: 0) }
        s.cyl(0.045, 0.014, 0.44, 0.122, -0.66, c.vermilion, seg: 12)
        s.cyl(0.045, 0.014, 0.68, 0.122, -0.66, c.vermilion, seg: 12)
        // 松
        s.at(-0.58, 0.06, -0.56) {
            s.rod(V3(0, 0, 0), V3(0.07, 0.26, 0.02), 0.030, c.darkWood, seg: 8)
            s.rod(V3(0.07, 0.24, 0.02), V3(-0.04, 0.48, 0), 0.022, c.darkWood, seg: 8)
            s.rod(V3(0.05, 0.28, 0.02), V3(0.24, 0.36, 0.06), 0.014, c.darkWood, seg: 6)
            for (x, y, z, r) in [(Float(-0.04), Float(0.50), Float(0), Float(0.19)), (0.24, 0.38, 0.06, 0.14), (-0.16, 0.36, 0.06, 0.12)] {
                s.ball(r, x, y, z, c.accent.shade(-0.25), sy: 0.42, seg: 10)
                s.ball(r * 0.7, x + 0.02, y + r * 0.26, z, c.accent.shade(-0.08), sy: 0.42, seg: 9)
            }
            s.rod(V3(-0.02, 0.32, 0.01), V3(-0.16, 0.35, 0.06), 0.011, c.darkWood, seg: 6)
        }
    }
}
