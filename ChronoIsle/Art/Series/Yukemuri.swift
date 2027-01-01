import Foundation

/// 湯煙小巷：熱湯、燈籠與不趕時間的夜晚。
extension IsleSeriesArt {
    static let yukemuri: [IsleSeriesArt] = [
        IsleSeriesArt(.yukemuri, "lantern_izakaya", "燈籠居酒屋", .ed1Common, .single, "#8A5A3C", "#3B3F4C", "#E5483B", "推開暖簾，先說一聲：今天辛苦了", izakaya),
        IsleSeriesArt(.yukemuri, "takoyaki_cart", "章魚燒小攤", .ed1Common, .single, "#E5483B", "#FFF4DC", "#F6BD60", "外脆內燙，急不得，跟專注一樣", takoyaki),
        IsleSeriesArt(.yukemuri, "rickshaw_stand", "人力車驛", .ed1Common, .single, "#B23A2E", "#2B2D3A", "#F1E3D3", "慢慢走，才看得見巷子裡的貓", rickshaw),
        IsleSeriesArt(.yukemuri, "lucky_cat", "招財貓社", .ed1Common, .single, "#FDFBF6", "#D1382C", "#F6C453", "左手招好運，右手收手機", luckyCat),
        IsleSeriesArt(.yukemuri, "public_bath", "黃昏錢湯", .ed2Craft, .square, "#F3E3C7", "#45576B", "#4BA3C3", "高高的煙囪冒著煙，全鎮都知道水熱了", publicBath),
        IsleSeriesArt(.yukemuri, "lantern_tower", "祭典提燈櫓", .ed2Craft, .single, "#D1382C", "#FFF4DC", "#F6BD60", "太鼓一響，整條街的燈都跟著亮", lanternTower),
        IsleSeriesArt(.yukemuri, "steam_street", "湯煙橫丁", .ed3Landmark, .trio, "#9C6B46", "#45576B", "#F08A4B", "一條街走到底，每一扇窗後面都有熱氣", steamStreet),
        IsleSeriesArt(.yukemuri, "cloud_ryokan", "雲見湯宿", .ed4Wonder, .corner, "#F1E3D3", "#2F4858", "#F6BD60", "抱著庭園的老旅館，湯池裡盛著整片月色", cloudRyokan),
    ]

    private static func izakaya(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(-0.05))
        let b = s.block(0.66, 0.36, 0.52, -0.02, 0.035, -0.12, c.main)
        for side in IsleSide.allCases {
            s.face(b, side) {
                let n = 6
                for i in 0...n { s.box(0.014, 0.34, 0.012, b.width(side) * (Float(i) / Float(n) - 0.5) * 0.98, 0, 0, c.darkWood, bevel: 0) }
            }
        }
        s.face(b) {
            s.slidingDoor(c, 0.14, 0.24, 0.22)
            s.window(c, -0.17, 0.08, 0.20, 0.13, .shoji, frame: c.darkWood)
            s.noren(0.14, 0.255, 0.24, 0.07, c.accent, pieces: 4, out: 0.036)
        }
        s.windows(b, c, cols: 2, w: 0.14, h: 0.12, base: 0.12, .shoji, sides: [.right, .back, .left], frame: c.darkWood)
        s.gableRoof(b, 0.21, c.second, wall: c.main.shade(0.12), over: 0.07, ribs: 9)
        s.box(0.34, 0.085, 0.030, -0.02, 0.385, 0.222, c.darkWood, bevel: 0.004)
        s.at(-0.02, 0.385, 0.222) { s.sign(0, 0.008, 0.30, 0.068, c.cream, c.ink, out: 0.004, strokes: 3) }
        for x in [Float(-0.33), -0.24, 0.30] {
            s.cyl(0.003, 0.05, x, 0.33, 0.20, c.ink, seg: 4)
            s.chochin(c, x, 0.285, 0.20, 0.034)
        }
        s.barrel(c, -0.33, 0.035, 0.27, 1.1)
        s.barrel(c, -0.24, 0.035, 0.31, 0.9)
        s.box(0.10, 0.10, 0.012, 0.35, 0.035, 0.30, c.ink, bevel: 0)
        s.box(0.07, 0.05, 0.016, 0.35, 0.07, 0.30, c.cream, bevel: 0)
        s.smoke(0.2, 0.62, -0.2)
    }

    private static func takoyaki(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone)
        for side in [Float(-1), 1] { s.wheel(side * 0.30, 0.125, -0.02, 0.09, c.darkWood, hub: c.gold) }
        let b = s.block(0.56, 0.17, 0.36, 0, 0.12, 0, c.main)
        s.face(b) { s.sign(0, 0.035, 0.40, 0.10, c.second, c.main, strokes: 4) }
        for side in [IsleSide.right, .left, .back] { s.face(b, side) { s.box(b.width(side) * 0.7, 0.10, 0.012, 0, 0.035, 0, c.second, bevel: 0) } }
        s.box(0.62, 0.022, 0.42, 0, 0.29, 0, c.wood.shade(0.2))
        // 鐵板與一顆顆章魚燒
        s.box(0.28, 0.022, 0.18, -0.10, 0.312, 0.05, c.ink, bevel: 0.003)
        for i in 0..<15 { s.ball(0.021, -0.20 + Float(i % 5) * 0.050, 0.340, 0.0 + Float(i / 5) * 0.050, IslePaint(0.80, 0.52, 0.26).shade(Float(i % 4) * 0.07 - 0.1), seg: 8) }
        s.box(0.13, 0.012, 0.08, 0.17, 0.312, 0.08, c.cream, bevel: 0)
        for i in 0..<3 {
            s.ball(0.020, 0.13 + Float(i) * 0.040, 0.338, 0.08, IslePaint(0.72, 0.42, 0.20), seg: 8)
            s.ball(0.010, 0.13 + Float(i) * 0.040, 0.357, 0.08, IslePaint(0.45, 0.66, 0.30), seg: 5)
        }
        for x in [Float(-0.28), 0.28] { for z in [Float(-0.18), 0.18] { s.cyl(0.012, 0.34, x, 0.30, z, c.darkWood, seg: 6) } }
        for side in [Float(1), -1] {
            s.at(0, 0, 0, yaw: side > 0 ? 0 : .pi) { s.awning(0, 0.72, 0.68, 0.28, c.main, c.second, drop: 0.10) }
        }
        s.box(0.70, 0.022, 0.030, 0, 0.712, 0, c.main.shade(-0.2), bevel: 0.004)
        // 屋頂上的小章魚
        s.ball(0.085, 0, 0.825, 0, IslePaint(0.90, 0.36, 0.30), sy: 1.05, seg: 14)
        for i in 0..<6 { let a = Float(i) / 6 * 2 * .pi; s.ball(0.030, cos(a) * 0.075, 0.750, sin(a) * 0.075, IslePaint(0.90, 0.36, 0.30).shade(-0.06), seg: 7) }
        for x in [Float(-0.030), 0.030] { s.ball(0.013, x, 0.840, 0.080, c.ink, seg: 6) }
        s.at(0, 0.905, 0, roll: 0.2) { s.cone(0.05, 0.03, 0.03, 0, 0, 0, c.white, seg: 10) }
        s.cyl(0.003, 0.05, 0.26, 0.545, 0.245, c.ink, seg: 4)
        s.chochin(c, 0.26, 0.515, 0.245, 0.036)
        s.cyl(0.003, 0.05, -0.26, 0.545, 0.245, c.ink, seg: 4)
        s.chochin(c, -0.26, 0.515, 0.245, 0.036)
        s.smoke(-0.1, 0.42, 0.05)
    }

    private static func rickshaw(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone.shade(0.04))
        for i in 0..<5 { s.box(0.90, 0.005, 0.006, 0, 0.034, -0.36 + Float(i) * 0.18, c.stone.shade(-0.16), bevel: 0) }
        for side in [Float(-1), 1] {
            s.at(side * 0.165, 0.205, -0.06, yaw: .pi / 2) {
                s.ring(0.155, 0.012, 0, 0, 0, c.ink, seg: 22)
                for i in 0..<5 { s.at(0, 0, 0, roll: Float(i) * .pi / 5) { s.box(0.30, 0.008, 0.008, 0, -0.004, 0, c.gold, bevel: 0) } }
                s.ball(0.022, 0, 0, 0, c.gold, seg: 7)
            }
            s.rod(V3(side * 0.13, 0.21, -0.10), V3(side * 0.11, 0.165, 0.38), 0.010, c.darkWood)
        }
        s.rod(V3(-0.17, 0.205, -0.06), V3(0.17, 0.205, -0.06), 0.010, c.iron)
        s.rod(V3(-0.125, 0.165, 0.375), V3(0.125, 0.165, 0.375), 0.010, c.darkWood)
        s.cyl(0.010, 0.13, 0, 0.035, 0.34, c.darkWood, seg: 6)
        s.rod(V3(0, 0.16, 0.34), V3(0, 0.168, 0.375), 0.010, c.darkWood)
        s.box(0.27, 0.07, 0.25, 0, 0.20, -0.07, c.main, bevel: 0.014)
        s.box(0.24, 0.035, 0.20, 0, 0.27, -0.06, c.accent, bevel: 0.012)
        s.at(0, 0.27, -0.18, pitch: -0.18) { s.box(0.26, 0.17, 0.035, 0, 0, 0, c.main, bevel: 0.012); s.box(0.22, 0.13, 0.022, 0, 0.02, 0.016, c.accent, bevel: 0.008) }
        for side in [Float(-1), 1] { s.box(0.022, 0.06, 0.20, side * 0.128, 0.26, -0.07, c.main.shade(-0.1), bevel: 0.008) }
        // 摺疊車篷
        for i in 0..<5 {
            let a0 = -0.15 + Float(i) * 0.36, a1 = a0 + 0.36, r: Float = 0.25
            let p0 = V3(0, 0.33 + sin(a0) * 0 + cos(a0) * r, -0.14 + sin(a0) * r * 0.9), p1 = V3(0, 0.33 + cos(a1) * r, -0.14 + sin(a1) * r * 0.9)
            _ = (p0, p1)
        }
        let hood: [(z: Float, y: Float)] = [(0.06, 0.60), (-0.05, 0.635), (-0.16, 0.61), (-0.235, 0.54), (-0.265, 0.43)]
        for i in 0..<(hood.count - 1) {
            let a = hood[i], b = hood[i + 1]
            s.prism([(a.z, a.y), (b.z, b.y), (b.z * 0.93, b.y - 0.020), (a.z * 0.93, a.y - 0.020)], from: -0.145, to: 0.145, c.second.shade(Float(i % 2) * 0.10))
        }
        for side in [Float(-1), 1] { for p in hood { s.rod(V3(side * 0.138, 0.30, -0.15), V3(side * 0.138, p.y - 0.008, p.z * 0.97), 0.005, c.gold, seg: 4) } }
        s.box(0.16, 0.02, 0.08, 0, 0.145, 0.12, c.darkWood, bevel: 0.003)
        for side in [Float(-1), 1] { s.rod(V3(side * 0.06, 0.155, 0.10), V3(side * 0.10, 0.21, 0.0), 0.008, c.darkWood) }
        // 驛站立牌與燈
        s.box(0.035, 0.44, 0.035, 0.34, 0.035, -0.32, c.darkWood, bevel: 0.004)
        s.at(0.34, 0.26, -0.30) { s.sign(0, 0, 0.10, 0.20, c.cream, c.ink, strokes: 3) }
        s.hip(0.16, 0.05, 0.12, 0.34, 0.475, -0.31, c.second, topW: 0.3, topD: 0.1)
        s.rod(V3(0.34, 0.44, -0.32), V3(0.25, 0.44, -0.32), 0.006, c.darkWood)
        s.chochin(c, 0.25, 0.375, -0.32, 0.036)
        s.box(0.006, 0.04, 0.006, 0.25, 0.405, -0.32, c.ink, bevel: 0)
        s.bush(c, -0.34, 0.035, -0.34, 0.06)
    }

    private static func luckyCat(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.stone)
        s.box(0.60, 0.09, 0.52, 0, 0.035, -0.06, c.darkStone)
        s.box(0.48, 0.055, 0.40, 0, 0.125, -0.06, c.second, bevel: 0.014)
        for x in [Float(-0.22), 0.22] { for z in [Float(-0.24), 0.12] { s.ball(0.018, x, 0.165, z, c.gold, seg: 6) } }
        let y: Float = 0.18, z: Float = -0.06, pink = IslePaint(0.98, 0.72, 0.72)
        s.ball(0.185, 0, y + 0.15, z, c.main, sy: 1.0, sz: 0.88, seg: 18)
        s.ball(0.165, 0, y + 0.395, z + 0.01, c.main, sx: 1.08, sy: 0.90, sz: 0.92, seg: 18)
        for side in [Float(-1), 1] {
            s.at(side * 0.105, y + 0.485, z, roll: side * -0.28) {
                s.hip(0.095, 0.10, 0.06, 0, 0, 0, side > 0 ? IslePaint(0.90, 0.56, 0.30) : c.main, topW: 0.1, topD: 0.3)
                s.hip(0.055, 0.060, 0.02, 0, 0.012, 0.024, pink, topW: 0.1, topD: 0.3)
            }
            s.ball(0.017, side * 0.060, y + 0.415, z + 0.148, c.ink, sy: 1.2, sz: 0.5, seg: 7)
            s.ball(0.020, side * 0.100, y + 0.370, z + 0.132, pink, sz: 0.4, seg: 7)
            s.ball(0.058, side * 0.090, y + 0.022, z + 0.130, c.main, sy: 0.75, sz: 1.1, seg: 10)
        }
        s.ball(0.013, 0, y + 0.382, z + 0.162, pink, seg: 6)
        s.ring(0.118, 0.019, 0, y + 0.272, z + 0.01, c.second, flat: true, seg: 22)
        s.ball(0.032, 0, y + 0.250, z + 0.140, c.gold, seg: 9)
        // 招手
        s.rod(V3(0.150, y + 0.20, z + 0.03), V3(0.195, y + 0.42, z + 0.05), 0.044, c.main, seg: 10)
        s.ball(0.056, 0.197, y + 0.445, z + 0.055, c.main, seg: 11)
        // 小判
        s.at(-0.055, y + 0.055, z + 0.170, pitch: -0.12) {
            s.ball(0.075, 0, 0.06, 0, c.gold, sx: 0.72, sz: 0.22, seg: 14)
            s.box(0.014, 0.060, 0.008, 0, 0.03, 0.015, c.gold.shade(-0.35), bevel: 0)
        }
        s.ball(0.050, -0.125, y + 0.155, z + 0.135, c.main, seg: 10)
        s.ball(0.045, 0.02, y + 0.36, z - 0.170, IslePaint(0.90, 0.56, 0.30), sz: 0.3, seg: 8)
        for side in [Float(-1), 1] {
            s.cyl(0.010, 0.27, side * 0.36, 0.035, 0.26, c.darkWood, seg: 6)
            s.rod(V3(side * 0.36, 0.295, 0.26), V3(side * 0.36, 0.295, 0.31), 0.006, c.darkWood)
            s.chochin(c, side * 0.36, 0.24, 0.31, 0.034)
            s.box(0.005, 0.03, 0.005, side * 0.36, 0.268, 0.31, c.ink, bevel: 0)
        }
        s.box(0.20, 0.07, 0.08, 0, 0.035, 0.30, c.darkWood, bevel: 0.006)
        for i in 0..<4 { s.box(0.165, 0.008, 0.007, 0, 0.105, 0.275 + Float(i) * 0.016, c.wood, bevel: 0) }
    }

    private static func publicBath(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.stone.shade(0.02))
        let b = s.block(1.42, 0.44, 1.04, -0.06, 0.035, -0.22, c.main)
        for side in IsleSide.allCases { s.face(b, side) { s.box(b.width(side) + 0.006, 0.11, 0.012, 0, 0, 0, c.wood.shade(-0.1), bevel: 0); s.box(b.width(side) + 0.004, 0.018, 0.016, 0, 0.24, 0, c.darkWood, bevel: 0) } }
        s.windows(b, c, cols: 4, w: 0.17, h: 0.11, base: 0.28, .shoji, frame: c.darkWood)
        s.curvedRoof(1.68, 1.30, 0.34, -0.06, b.top, -0.22, c.second, lift: 0.05, ridge: 0.58)
        // 玄關：唐破風
        let porch = s.block(0.54, 0.34, 0.30, -0.06, 0.035, 0.42, c.main.shade(0.06))
        s.face(porch) {
            s.slidingDoor(c, 0, 0.40, 0.24)
            s.noren(0, 0.300, 0.44, 0.11, c.accent, pieces: 5, out: 0.036)
            s.box(0.10, 0.055, 0.004, 0, 0.225, 0.041, c.white, bevel: 0)
        }
        s.gableRoof(porch, 0.17, c.second.shade(0.05), wall: c.darkWood, over: 0.08, alongZ: true, ribs: 5)
        s.disc(0.050, 0.014, -0.06, 0.445, 0.572, c.gold, seg: 14)
        // 大煙囪
        s.box(0.24, 0.10, 0.24, 0.72, 0.035, -0.70, c.brick)
        s.cone(0.085, 0.065, 1.22, 0.72, 0.135, -0.70, c.white.shade(-0.04), seg: 16)
        for y in [Float(0.95), 1.16] { s.cyl(0.078, 0.06, 0.72, y, -0.70, c.accent, seg: 16) }
        s.cyl(0.080, 0.025, 0.72, 1.345, -0.70, c.darkStone, seg: 16)
        s.smoke(0.72, 1.40, -0.70)
        // 鞋櫃、單車、長椅
        for i in 0..<4 { s.box(0.085, 0.085, 0.075, -0.70 + Float(i % 2) * 0.09, 0.035 + Float(i / 2) * 0.09, 0.40, c.wood.shade(Float(i % 3) * 0.1), bevel: 0.006) }
        s.bench(c, 0.44, 0.035, 0.42, w: 0.24)
        s.tree(c, 0.76, 0.035, 0.60, 1.05)
        s.lamp(c, -0.62, 0.035, 0.80, h: 0.30)
        s.lamp(c, 0.42, 0.035, 0.80, h: 0.30)
        for i in 0..<4 { s.box(0.30, 0.010, 0.085, -0.06, 0.035, 0.64 + Float(i) * 0.090, c.darkStone.shade(Float(i % 2) * 0.1), bevel: 0.004) }
        s.pot(c, -0.38, 0.035, 0.64, 1.3, c.pink)
        s.pot(c, 0.26, 0.035, 0.64, 1.3, c.pink)
    }

    private static func lanternTower(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.sand)
        for x in [Float(-1), 1] { for z in [Float(-1), 1] { s.rod(V3(x * 0.27, 0.035, z * 0.27), V3(x * 0.20, 1.06, z * 0.20), 0.020, c.main, seg: 7) } }
        for (y, w) in [(Float(0.40), Float(0.60)), (0.73, 0.54)] {
            s.box(w, 0.030, w, 0, y, 0, c.wood.shade(0.1), bevel: 0.004)
            for side in IsleSide.allCases {
                s.at(0, y, 0, yaw: side.yaw) {
                    s.box(w - 0.04, 0.085, 0.008, 0, 0.03, w / 2 - 0.012, c.second, bevel: 0)
                    for i in 0..<4 { s.box((w - 0.04) / 8, 0.086, 0.012, -(w - 0.04) * (0.4375 - Float(i) * 0.25), 0.0295, w / 2 - 0.012, c.main, bevel: 0) }
                }
            }
        }
        // 太鼓
        s.at(0, 0.94, 0, pitch: .pi / 2) {
            s.lathe([(0.100, -0.12), (0.130, 0), (0.100, 0.12)], 0, 0, 0, c.vermilion, seg: 18)
            s.cyl(0.098, 0.014, 0, 0.116, 0, c.cream, seg: 18)
            s.cyl(0.098, 0.014, 0, -0.130, 0, c.cream, seg: 18)
        }
        s.box(0.16, 0.06, 0.10, 0, 0.76, 0, c.darkWood, bevel: 0.004)
        s.curvedRoof(0.66, 0.66, 0.26, 0, 1.06, 0, c.main.shade(-0.08), lift: 0.06, ridge: 0.06, trim: c.gold)
        s.ball(0.032, 0, 1.345, 0, c.gold, seg: 9)
        // 往四角拉出的燈串
        for (i, corner) in [(Float(1), Float(1)), (-1, 1), (1, -1), (-1, -1)].enumerated() {
            let x = corner.0 * 0.43, z = corner.1 * 0.43
            s.cyl(0.011, 0.44, x, 0.035, z, c.darkWood, seg: 6)
            let from = V3(corner.0 * 0.27, 0.73, corner.1 * 0.27), to = V3(x, 0.465, z)
            s.rod(from, to, 0.004, c.ink, seg: 4)
            for k in 1...3 {
                let p = from + (to - from) * (Float(k) / 3.6)
                s.chochin(c, p.x, p.y - 0.040, p.z, 0.026, (i + k) % 2 == 0 ? c.lantern : c.paper)
            }
        }
        s.face(IsleBlock(w: 0.5, h: 0.3, d: 0.5, x: 0, y: 0.035, z: 0)) {
            for i in 0..<6 { s.box(0.18, 0.012, 0.016, 0.0, 0.03 + Float(i) * 0.062, -0.015, c.wood, bevel: 0) }
            for side in [Float(-1), 1] { s.box(0.014, 0.38, 0.016, side * 0.09, 0, -0.015, c.wood, bevel: 0) }
        }
    }

    private static func steamStreet(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.trio, c.stone.shade(-0.02))
        for i in 0..<12 { s.box(0.22, 0.008, 0.16, -1.30 + Float(i) * 0.236, 0.035, 0.30, c.darkStone.shade(Float(i % 3) * 0.08), bevel: 0.003) }
        let walls = [c.main, c.cream, c.main.shade(0.14), IslePaint(0.55, 0.44, 0.40)]
        let roofs = [c.second, c.slate, IslePaint(0.50, 0.30, 0.26), c.second.shade(0.10)]
        let heights: [Float] = [0.52, 0.36, 0.60, 0.40]
        for i in 0..<4 {
            let x: Float = -1.05 + Float(i) * 0.70
            let b = s.block(0.62, heights[i], 0.56, x, 0.035, -0.14, walls[i])
            s.face(b) {
                s.slidingDoor(c, i % 2 == 0 ? 0.14 : -0.14, 0.22, 0.20)
                s.window(c, i % 2 == 0 ? -0.15 : 0.15, 0.08, 0.17, 0.11, .shoji, frame: c.darkWood)
                s.noren(i % 2 == 0 ? 0.14 : -0.14, 0.232, 0.22, 0.06, [c.accent, c.second, c.vermilion, IslePaint(0.36, 0.58, 0.46)][i], pieces: 3, out: 0.036)
                if heights[i] > 0.5 {
                    s.window(c, -0.13, 0.34, 0.16, 0.10, .shoji, frame: c.darkWood)
                    s.window(c, 0.13, 0.34, 0.16, 0.10, .shoji, frame: c.darkWood)
                }
                s.box(0.64, 0.020, 0.10, 0, 0.262, 0.05, roofs[i].shade(-0.1), bevel: 0.003)
            }
            s.windows(b, c, cols: 2, w: 0.13, h: 0.10, base: 0.10, .shoji, sides: i == 0 ? [.left, .back] : i == 3 ? [.right, .back] : [.back], frame: c.darkWood)
            if heights[i] > 0.5 {
                for side in [IsleSide.left, .right] { s.face(b, side) { s.window(c, 0, 0.40, 0.14, 0.09, .shoji, frame: c.darkWood) } }
            }
            s.gableRoof(b, 0.19, roofs[i], wall: walls[i].shade(-0.1), over: 0.032, ribs: 7)
            s.cyl(0.003, 0.05, x + (i % 2 == 0 ? -0.02 : 0.02), 0.255, 0.215, c.ink, seg: 4)
            s.chochin(c, x + (i % 2 == 0 ? -0.02 : 0.02), 0.218, 0.215, 0.034)
        }
        s.smoke(-1.05, 0.80, -0.14)
        s.smoke(0.35, 0.90, -0.14)
        // 街口木門
        for z in [Float(0.14), 0.42] { s.box(0.040, 0.52, 0.040, 1.40, 0.035, z, c.darkWood, bevel: 0.005) }
        s.at(1.40, 0.555, 0.28, yaw: .pi / 2) { s.gableRoof(IsleBlock(w: 0.38, h: 0, d: 0.06, x: 0, y: 0, z: 0), 0.05, c.second, wall: c.darkWood, over: 0.035) }
        s.at(1.424, 0.42, 0.28, yaw: .pi / 2) { s.sign(0, 0, 0.24, 0.09, c.cream, c.ink, strokes: 3) }
        // 足湯
        s.pond(0.38, 0.18, -1.14, 0.035, 0.36, rim: c.wood, water: IslePaint(0.50, 0.82, 0.80, finish: .gloss), h: 0.05)
        s.smoke(-1.14, 0.12, 0.36)
        s.lamp(c, -0.35, 0.035, 0.41, h: 0.26)
        s.lamp(c, 0.70, 0.035, 0.41, h: 0.26)
        s.barrel(c, 0.06, 0.035, 0.22)
    }

    private static func cloudRyokan(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.corner, c.stone.shade(-0.02))
        // 主棟沿後方，側棟往前伸
        let main = s.block(1.68, 0.30, 0.66, 0, 0.035, -0.56, c.main)
        let wing = s.block(0.62, 0.30, 0.94, -0.54, 0.035, 0.24, c.main)
        let wood = c.darkWood
        for (b, sides) in [(main, [IsleSide.front, .right, .back, .left]), (wing, [IsleSide.front, .right, .left])] {
            for side in sides { s.face(b, side) { s.box(b.width(side) + 0.006, 0.05, 0.012, 0, 0, 0, wood, bevel: 0); s.box(b.width(side) + 0.004, 0.02, 0.014, 0, 0.26, 0, wood, bevel: 0) } }
        }
        s.face(main) {
            s.slidingDoor(c, 0.20, 0.34, 0.22)
            s.noren(0.20, 0.258, 0.34, 0.06, c.second, pieces: 4, out: 0.036)
            s.window(c, 0.64, 0.08, 0.26, 0.14, .shoji, frame: wood)
        }
        s.windows(main, c, cols: 5, w: 0.22, h: 0.13, base: 0.09, .shoji, sides: [.right, .back, .left], frame: wood)
        s.windows(wing, c, cols: 2, w: 0.20, h: 0.14, base: 0.08, .shoji, sides: [.front, .right, .left], frame: wood)
        s.curvedRoof(0.84, 1.20, 0.22, -0.54, wing.top, 0.24, c.second, lift: 0.04, ridge: 0.60)
        s.curvedRoof(1.88, 0.86, 0.20, 0, main.top, -0.56, c.second, lift: 0.05, ridge: 0.70)
        let upper = s.block(1.06, 0.28, 0.46, -0.06, main.top + 0.10, -0.56, c.main)
        s.windows(upper, c, cols: 4, w: 0.17, h: 0.12, base: 0.12, .shoji, frame: wood)
        s.face(upper) { s.balcony(c, 0, 0.075, 1.02, 0.09, c.vermilion, floor: wood) }
        s.curvedRoof(1.34, 0.74, 0.20, -0.06, upper.top, -0.56, c.second, lift: 0.05, ridge: 0.62)
        let tower = s.block(0.40, 0.24, 0.34, 0.20, upper.top + 0.10, -0.56, c.main)
        s.windows(tower, c, cols: 2, w: 0.12, h: 0.10, base: 0.11, .shoji, frame: wood)
        s.curvedRoof(0.62, 0.56, 0.24, 0.20, tower.top, -0.56, c.second, lift: 0.06, ridge: 0.3, trim: c.accent)
        // 庭園湯池（缺口側不能伸出去，所以貼著側棟前緣）
        s.pond(0.48, 0.20, 0.14, 0.035, -0.14, rim: c.darkStone, water: IslePaint(0.46, 0.80, 0.78, finish: .gloss), h: 0.04)
        for (x, r) in [(Float(-0.10), Float(0.040)), (0.38, 0.045), (0.14, 0.03)] { s.ball(r, x, 0.055, -0.07, c.stone.shade(-0.1), sy: 0.7, seg: 7) }
        s.smoke(0.14, 0.12, -0.14)
        s.smoke(-0.3, 0.7, -0.6)
        s.tree(c, 0.78, 0.035, -0.18, 0.72, IslePaint(0.90, 0.42, 0.26))
        s.lamp(c, 0.50, 0.035, -0.10, h: 0.22)
        for x in [Float(-0.84), -0.16] { s.chochin(c, x, 0.20, 0.80, 0.034); s.cyl(0.008, 0.26, x, 0.035, 0.84, wood, seg: 6); s.rod(V3(x, 0.29, 0.84), V3(x, 0.27, 0.80), 0.006, wood); s.box(0.005, 0.045, 0.005, x, 0.23, 0.80, c.ink, bevel: 0) }
    }
}
