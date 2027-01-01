import Foundation

/// 銀河驛站：月台、火箭與很慢的光。
extension IsleSeriesArt {
    static let galaxy: [IsleSeriesArt] = [
        IsleSeriesArt(.galaxy, "moon_rover", "月面探測車", .ed1Common, .single, "#E8ECF4", "#F59E0B", "#38BDF8", "時速零點一公里，看得比誰都仔細", moonRover),
        IsleSeriesArt(.galaxy, "signal_dish", "聆聽星星的天線", .ed1Common, .single, "#EEF2FA", "#64748B", "#F43F5E", "它在聽，宇宙有沒有話想說", signalDish),
        IsleSeriesArt(.galaxy, "landing_capsule", "返航艙", .ed1Common, .single, "#F1F5F9", "#F97316", "#FDE68A", "去過很遠的地方，還是回到這片草地", landingCapsule),
        IsleSeriesArt(.galaxy, "crystal_garden", "星晶花園", .ed1Common, .single, "#8B7CF6", "#5EEAD4", "#F9A8D4", "不澆水也會長大，只要有人抬頭", crystalGarden),
        IsleSeriesArt(.galaxy, "moon_seat", "月亮鞦韆", .ed1Common, .single, "#FDE68A", "#6366F1", "#F8FAFC", "坐上去，晃一晃，今天就過完了", moonSeat),
        IsleSeriesArt(.galaxy, "friendly_ufo", "迷路的飛碟", .ed2Craft, .single, "#CBD5E1", "#34D399", "#A78BFA", "他們只是來問路，順便借走一頭牛", friendlyUFO),
        IsleSeriesArt(.galaxy, "lunar_base", "月球基地", .ed2Craft, .duo, "#F1F5F9", "#38BDF8", "#F97316", "氧氣充足，訊號微弱，心情很好", lunarBase),
        IsleSeriesArt(.galaxy, "planetarium", "星象館", .ed2Craft, .square, "#E8ECF4", "#4338CA", "#FDE68A", "燈暗下來，天花板就成了宇宙", planetarium),
        IsleSeriesArt(.galaxy, "starlight_express", "銀河列車", .ed3Landmark, .quad, "#1E3A8A", "#F8FAFC", "#FBBF24", "下一站：天鵝座。請勿沉迷窗外以外的螢幕", starlightExpress),
        IsleSeriesArt(.galaxy, "launch_pad", "倒數發射台", .ed3Landmark, .square, "#F8FAFC", "#EF4444", "#FDBA74", "三、二、一——把雜念留在地面", launchPad),
    ]

    private static func moonGround(_ s: IsleSculptor, _ footprint: IsleFootprint, _ craters: [(Float, Float, Float)]) {
        let dust = IslePaint(0.78, 0.80, 0.87)
        s.pad(footprint, dust)
        for p in craters { s.cyl(p.2, 0.004, p.0, 0.034, p.1, dust.shade(-0.16), seg: 16); s.ring(p.2, p.2 * 0.14, p.0, 0.036, p.1, dust.shade(0.12), flat: true, seg: 18) }
    }

    private static func moonRover(_ s: IsleSculptor, _ c: IslePalette) {
        moonGround(s, .single, [(-0.28, 0.30, 0.09), (0.34, -0.32, 0.07), (0.36, 0.34, 0.05)])
        for x in [Float(-0.22), 0, 0.22] { for z in [Float(-0.20), 0.20] {
            s.disc(0.075, 0.06, x, 0.11, z - 0.03, c.ink, seg: 14)
            s.disc(0.040, 0.068, x, 0.11, z - 0.034, c.steel, seg: 12)
            s.rod(V3(x, 0.11, z * 0.8), V3(x * 0.7, 0.19, z * 0.55), 0.010, c.steel)
        } }
        s.box(0.50, 0.10, 0.28, 0, 0.17, 0, c.main, bevel: 0.02)
        s.box(0.51, 0.020, 0.285, 0, 0.20, 0, c.second, bevel: 0)
        s.box(0.10, 0.07, 0.30, -0.16, 0.265, 0, c.gold, bevel: 0.006)
        // 太陽能板
        for side in [Float(-1), 1] { s.at(-0.06, 0.335, side * 0.17, pitch: side * 0.18) { s.box(0.36, 0.012, 0.19, 0, 0, 0, c.steel, bevel: 0); for i in 0..<4 { for k in 0..<2 { s.box(0.078, 0.014, 0.080, -0.129 + Float(i) * 0.086, 0.001, -0.044 + Float(k) * 0.088, IslePaint(0.16, 0.30, 0.66, finish: .gloss), bevel: 0) } } } }
        s.cyl(0.014, 0.10, -0.06, 0.26, 0, c.steel, seg: 7)
        s.box(0.03, 0.02, 0.22, -0.06, 0.325, 0, c.steel, bevel: 0)
        // 桅杆相機像一張臉
        s.cyl(0.015, 0.26, 0.17, 0.26, 0.04, c.steel, seg: 8)
        s.box(0.10, 0.075, 0.16, 0.18, 0.52, 0.04, c.main, bevel: 0.016)
        for z in [Float(0.0), 0.08] { s.at(0.232, 0.558, z, yaw: .pi / 2) { s.disc(0.026, 0.012, 0, 0, -0.004, c.ink, seg: 12); s.disc(0.014, 0.018, 0, 0, -0.004, c.lit(c.accent, day: 0.4), seg: 10) } }
        // 機械手臂與旗子
        s.rod(V3(0.24, 0.22, -0.08), V3(0.34, 0.32, -0.08), 0.013, c.steel)
        s.rod(V3(0.34, 0.32, -0.08), V3(0.42, 0.14, -0.06), 0.011, c.steel)
        s.ball(0.020, 0.34, 0.32, -0.08, c.second, seg: 8)
        s.ball(0.026, 0.42, 0.125, -0.06, c.second, seg: 8)
        s.flag(-0.36, 0.035, -0.32, c.white, c.second, h: 0.36)
        for i in 0..<5 { s.box(0.05, 0.003, 0.05, -0.38 + Float(i) * 0.05, 0.035, 0.18, IslePaint(0.66, 0.68, 0.76), bevel: 0) }
        IsleScenery.rock(s, 0.05, -0.38, 0.05, 0.04, IslePaint(0.66, 0.68, 0.76))
    }

    private static func signalDish(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(7)
        s.pad(.single, c.grass)
        let b = s.block(0.42, 0.22, 0.40, 0, 0.035, -0.06, c.main)
        s.face(b) { s.door(c, -0.09, 0.11, 0.17, c.second); s.window(c, 0.08, 0.08, 0.12, 0.08, .plain, frame: c.second) }
        s.windows(b, c, cols: 1, w: 0.14, h: 0.08, base: 0.08, .plain, sides: [.right, .left, .back], frame: c.second)
        s.parapet(b, c.second, floor: c.stone, h: 0.03)
        s.cone(0.10, 0.06, 0.16, 0, b.top, -0.06, c.second, seg: 12)
        s.moving(.sway(angle: 0.5), 0, b.top + 0.16, -0.06) {
            s.box(0.13, 0.05, 0.13, 0, 0, 0, c.steel, bevel: 0.008)
            for x in [Float(-0.055), 0.055] { s.box(0.018, 0.14, 0.05, x, 0.04, 0, c.steel, bevel: 0) }
            s.at(0, 0.16, 0.02, pitch: 0.85) {
                s.lathe([(0.03, -0.035), (0.16, 0.01), (0.27, 0.085), (0.335, 0.165)], 0, 0, 0, c.main, seg: 28)
                s.lathe([(0.322, 0.166), (0.26, 0.098), (0.15, 0.026), (0, 0.002)], 0, 0, 0, c.main.shade(-0.10), seg: 28)
                s.ring(0.330, 0.009, 0, 0.166, 0, c.accent, flat: true, seg: 30)
                for i in 0..<3 { let a = Float(i) * 2.094 + 0.5; s.rod(V3(cos(a) * 0.20, 0.055, sin(a) * 0.20), V3(0, 0.27, 0), 0.006, c.steel, seg: 4) }
                s.cone(0.022, 0.014, 0.05, 0, 0.25, 0, c.accent, seg: 8)
            }
        }
        s.fence(V3(-0.43, 0.035, 0.43), V3(0.43, 0.035, 0.43), 6, c.steel, h: 0.09)
        s.fence(V3(0.43, 0.035, 0.43), V3(0.43, 0.035, -0.43), 6, c.steel, h: 0.09)
        s.cyl(0.008, 0.42, -0.34, 0.035, -0.32, c.iron, seg: 5)
        for k in 0..<3 { s.box(0.10 - Float(k) * 0.02, 0.006, 0.006, -0.34, 0.30 + Float(k) * 0.05, -0.32, c.iron, bevel: 0) }
        s.ball(0.014, -0.34, 0.465, -0.32, c.lit(c.accent, day: 0.5), seg: 6)
        s.bush(c, -0.32, 0.035, 0.28, 0.065, flower: c.white)
    }

    private static func landingCapsule(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.single, c.grass)
        s.cyl(0.33, 0.008, 0, 0.032, 0, c.soil.shade(0.1), seg: 20)
        // 降落傘攤在地上
        for i in 0..<8 {
            let a = Float(i) / 8 * .pi + 2.6, b = Float(i + 1) / 8 * .pi + 2.6
            let p = V3(-0.10, 0.10, -0.16), q = V3(-0.10 + cos(a) * 0.32, 0.040, -0.10 + sin(a) * 0.30), r = V3(-0.10 + cos(b) * 0.32, 0.040, -0.10 + sin(b) * 0.30)
            s.polygon([p, r, q], i % 2 == 0 ? c.second : c.white)
            s.polygon([p, q, r], i % 2 == 0 ? c.second : c.white)
        }
        s.at(0.06, 0.035, 0.05, roll: -0.10) {
            s.lathe([(0.20, 0), (0.25, 0.05), (0.245, 0.09), (0.15, 0.33), (0.105, 0.40), (0, 0.415)], 0, 0, 0, c.main, seg: 26)
            s.lathe([(0.252, 0.045), (0.256, 0.065), (0.248, 0.092)], 0, 0, 0, c.second, seg: 26)
            s.ring(0.155, 0.008, 0, 0.325, 0, c.second, flat: true, seg: 22)
            for i in 0..<8 { s.at(0, 0.12, 0, yaw: Float(i) / 8 * 2 * .pi) { s.at(0, 0, 0.233, pitch: -0.38) { s.box(0.006, 0.20, 0.006, 0.08, 0, 0, c.stone, bevel: 0) } } }
            for (k, yaw) in [Float(0.35), 1.45, 3.1, 4.6].enumerated() {
                s.at(0, 0.18, 0, yaw: yaw) { s.at(0, 0.02, 0.215, pitch: -0.38) {
                    if k == 0 { s.box(0.13, 0.15, 0.014, 0, -0.05, -0.002, c.ink, bevel: 0.004); s.box(0.10, 0.12, 0.020, 0, -0.035, -0.002, c.window, bevel: 0) } else { s.disc(0.042, 0.016, 0, 0.02, -0.006, c.ink, seg: 14); s.disc(0.030, 0.022, 0, 0.02, -0.006, c.window, seg: 14) }
                } }
            }
        }
        // 太空人揮手
        s.at(0.30, 0.035, 0.32, yaw: 0.3) {
            for k in [Float(-0.018), 0.018] { s.cyl(0.014, 0.05, k, 0, 0, c.white, seg: 7) }
            s.ball(0.042, 0, 0.085, 0, c.white, sy: 1.1, seg: 10)
            s.box(0.05, 0.06, 0.025, 0, 0.06, -0.040, c.steel, bevel: 0.004)
            s.ball(0.036, 0, 0.155, 0, c.white, seg: 11)
            s.ball(0.029, 0, 0.155, 0.014, IslePaint(0.20, 0.30, 0.52, finish: .gloss), seg: 10)
            s.rod(V3(0.034, 0.10, 0), V3(0.075, 0.165, 0.005), 0.012, c.white)
            s.rod(V3(-0.034, 0.10, 0), V3(-0.060, 0.055, 0.01), 0.012, c.white)
            s.box(0.02, 0.012, 0.006, 0.012, 0.095, 0.038, c.second, bevel: 0)
        }
        s.flag(-0.34, 0.035, 0.30, c.white, c.second, h: 0.30)
    }

    private static func crystalGarden(_ s: IsleSculptor, _ c: IslePalette) {
        moonGround(s, .single, [(0.34, -0.34, 0.07)])
        s.cyl(0.36, 0.045, 0, 0.032, 0, IslePaint(0.46, 0.44, 0.60), seg: 9)
        s.cyl(0.31, 0.012, 0, 0.075, 0, IslePaint(0.30, 0.28, 0.46), seg: 18)
        func shard(_ x: Float, _ z: Float, _ r: Float, _ h: Float, _ paint: IslePaint, _ lean: Float, _ yaw: Float) {
            let p = c.lit(paint, day: 0.18).finished(.gloss)
            s.at(x, 0.080, z, yaw: yaw, roll: lean) { s.cone(r * 0.80, r, h * 0.72, 0, 0, 0, p, seg: 6); s.cone(r, 0.002, h * 0.28, 0, h * 0.72, 0, p.shade(0.28), seg: 6) }
        }
        shard(0, -0.04, 0.085, 0.68, c.main, 0.04, 0.3)
        shard(-0.13, 0.02, 0.060, 0.46, c.main.shade(0.16), 0.24, 0)
        shard(0.12, 0.03, 0.062, 0.50, c.second, -0.22, 0.2)
        shard(0.03, 0.14, 0.046, 0.30, c.accent, -0.10, 1.9)
        shard(-0.06, -0.17, 0.050, 0.40, c.second.shade(-0.1), 0.10, 1.4)
        shard(0.16, -0.14, 0.040, 0.32, c.accent, -0.30, 0.9)
        shard(-0.20, 0.14, 0.034, 0.20, c.accent.shade(0.2), 0.34, -0.4)
        shard(-0.20, -0.12, 0.032, 0.24, c.main, 0.36, 0.5)
        for i in 0..<9 { let a = Float(i) * 0.7 + 0.2; s.cyl(0.005, 0.05, cos(a) * 0.27, 0.085, sin(a) * 0.27, c.second.shade(-0.3), seg: 4); s.ball(0.018, cos(a) * 0.27, 0.142, sin(a) * 0.27, c.lit([c.accent, c.second, c.bulb][i % 3], day: 0.3), seg: 7) }
        for (x, z, y) in [(Float(0.39), Float(0.38), Float(0.09)), (-0.39, 0.38, 0.09), (-0.39, -0.38, 0.09)] { s.cone(0.03, 0.02, y, x, 0.035, z, c.stone, seg: 7); s.ball(0.026, x, y + 0.052, z, c.lit(c.main, day: 0.4), seg: 8) }
    }

    private static func moonSeat(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(3.6)
        s.pad(.single, c.second.shade(-0.1))
        for i in 0..<16 { s.ball(0.008, -0.42 + IsleScenery.noise(i, 1) * 0.84, 0.036, -0.42 + IsleScenery.noise(i, 2) * 0.84, c.bulb, sy: 0.4, seg: 5) }
        // 立架
        for x in [Float(-0.36), 0.36] { for z in [Float(-0.17), 0.13] { s.rod(V3(x, 0.035, z), V3(x * 0.94, 0.86, -0.02), 0.014, c.accent) }; s.star(0.055, x * 0.94, 0.90, -0.02, c.lit(c.main, day: 0.4), thick: 0.016) }
        s.rod(V3(-0.34, 0.85, -0.02), V3(0.34, 0.85, -0.02), 0.014, c.accent)
        s.moving(.bob(height: 0.02), 0, 0.50, -0.02) {
            let moon = c.lit(c.main, day: 0.35)
            // 彎月：外弧減內弧
            let n = 18
            func edge(_ i: Int, _ inner: Bool) -> V3 {
                let t = -2.50 + Float(i) / Float(n) * 2.75, r: Float = inner ? 0.190 : 0.25, shift = inner ? V3(0.064, 0.083, 0) : V3(0, 0, 0)
                return V3(cos(t) * r, sin(t) * r, 0) + shift
            }
            for i in 0..<n {
                let fade0 = sin(Float(i) / Float(n) * .pi), fade1 = sin(Float(i + 1) / Float(n) * .pi)
                let a = edge(i, false), b = edge(i + 1, false), p = edge(i, true), q = edge(i + 1, true)
                let z0 = V3(0, 0, 0.015 + 0.065 * fade0), z1 = V3(0, 0, 0.015 + 0.065 * fade1)
                let tone = moon.shade(Float(i % 2) * 0.03)
                s.polygon([a + z0, b + z1, q + z1, p + z0], tone)
                s.polygon([p - z0, q - z1, b - z1, a - z0], tone)
                s.polygon([a - z0, b - z1, b + z1, a + z0], tone)
                s.polygon([p + z0, q + z1, q - z1, p - z0], tone)
            }
            for x in [Float(-0.19), 0.20] { s.rod(V3(x, x < 0 ? -0.06 : 0.04, 0), V3(x * 1.2, 0.35, 0), 0.004, c.white, seg: 4) }
            // 坐著的小兔子
            s.ball(0.045, 0.02, -0.065, 0, c.white, sy: 1.1, seg: 10)
            s.ball(0.036, 0.02, 0.010, 0.006, c.white, seg: 10)
            for k in [Float(-0.015), 0.015] { s.ball(0.011, 0.02 + k, 0.066, 0, c.white, sy: 3.0, seg: 7); s.ball(0.005, 0.02 + k, 0.016, 0.040, c.ink, seg: 4) }
        }
        s.box(0.30, 0.006, 0.16, 0, 0.035, 0.24, c.accent, bevel: 0)
        s.bush(c, -0.36, 0.035, -0.36, 0.06, flower: c.main)
        s.bush(c, 0.36, 0.035, 0.34, 0.06, flower: c.pink)
    }

    private static func friendlyUFO(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(3.0)
        s.pad(.single, c.grass)
        for (r, h) in [(Float(0.34), Float(0.006)), (0.24, 0.010), (0.14, 0.014)] { s.ring(r, 0.026, 0, 0.033 + h * 0.3, 0, c.grass.shade(-0.16), flat: true, seg: 26) }
        // 光束
        s.cone(0.27, 0.10, 0.46, 0, 0.038, 0, c.lit(c.second, day: 0.35).faded(0.24), seg: 24)
        s.moving(.bob(height: 0.03), 0, 0.56, 0) {
            // 牛
            s.at(0.0, -0.40, 0.02, yaw: 0.5, roll: 0.12) {
                s.ball(0.062, 0, 0.06, 0, c.white, sx: 1.45, seg: 11)
                s.ball(0.030, 0.05, 0.085, 0.040, c.ink, sy: 0.9, sz: 0.5, seg: 8)
                s.ball(0.026, -0.045, 0.065, 0.045, c.ink, sz: 0.5, seg: 8)
                s.ball(0.038, 0.105, 0.085, 0, c.white, seg: 10)
                s.ball(0.022, 0.138, 0.074, 0, c.pink, seg: 8)
                for z in [Float(-0.022), 0.022] { s.ball(0.006, 0.128, 0.102, z, c.ink, seg: 4); s.cone(0.006, 0.001, 0.02, 0.100, 0.115, z, c.cream, seg: 4) }
                for (x, z) in [(Float(-0.05), Float(-0.03)), (-0.05, 0.03), (0.045, -0.03), (0.045, 0.03)] { s.cyl(0.011, 0.045, x, -0.020, z, c.white, seg: 6) }
            }
            s.lathe([(0.10, -0.045), (0.24, -0.020), (0.37, 0.030), (0.375, 0.045), (0.28, 0.090), (0.16, 0.125)], 0, 0, 0, c.main.finished(.metal), seg: 32)
            s.cyl(0.12, 0.02, 0, -0.060, 0, c.lit(c.second, day: 0.5), seg: 20)
            for i in 0..<12 { let a = Float(i) / 12 * 2 * .pi; s.ball(0.022, cos(a) * 0.345, 0.055, sin(a) * 0.345, c.lit([c.second, c.accent, c.gold.finished(.matte)][i % 3], day: 0.45), seg: 7) }
            s.ring(0.165, 0.012, 0, 0.122, 0, c.accent, flat: true, seg: 24)
            // 駕駛的外星人
            s.ball(0.060, 0, 0.165, 0, IslePaint(0.55, 0.88, 0.58), sy: 1.1, seg: 12)
            for k in [Float(-0.024), 0.024] { s.ball(0.019, k, 0.180, 0.046, c.ink, sy: 1.3, sz: 0.6, seg: 8) }
            s.ball(0.155, 0, 0.120, 0, c.glass, from: 0.5, to: 1, seg: 22)
            s.cyl(0.005, 0.06, 0, 0.272, 0, c.steel, seg: 5)
            s.ball(0.015, 0, 0.340, 0, c.lit(c.vermilion, day: 0.4), seg: 7)
        }
        s.fence(V3(-0.42, 0.035, -0.42), V3(0.42, 0.035, -0.42), 6, c.cream, h: 0.12)
        s.fence(V3(-0.42, 0.035, -0.42), V3(-0.42, 0.035, 0.42), 6, c.cream, h: 0.12)
        s.bush(c, 0.36, 0.035, 0.36, 0.06, flower: c.white)
    }

    private static func lunarBase(_ s: IsleSculptor, _ c: IslePalette) {
        moonGround(s, .duo, [(-0.04, 0.34, 0.08), (0.84, -0.36, 0.07), (0.20, -0.38, 0.05)])
        func dome(_ x: Float, _ z: Float, _ r: Float, _ glass: Bool) {
            s.cyl(r * 1.04, 0.07, x, 0.032, z, c.main.shade(-0.08), seg: 26)
            s.ring(r * 1.03, 0.010, x, 0.100, z, c.accent, flat: true, seg: 28)
            if glass {
                s.cyl(r * 0.9, 0.012, x, 0.100, z, c.grass, seg: 22)
                for i in 0..<5 { let a = Float(i) * 1.26; s.tree(c, x + cos(a) * r * 0.5, 0.110, z + sin(a) * r * 0.5, 0.42) }
                s.tree(c, x, 0.110, z, 0.62)
                for i in 0..<5 { s.at(x, 0.10, z, yaw: Float(i) * .pi / 5) { for k in 0..<8 { let a0 = Float(k) / 8 * .pi, a1 = Float(k + 1) / 8 * .pi; s.rod(V3(cos(a0) * r, sin(a0) * r, 0), V3(cos(a1) * r, sin(a1) * r, 0), 0.006, c.main, seg: 4) } } }
                s.ball(r * 0.985, x, 0.10, z, c.glass, from: 0.5, to: 1, seg: 24)
            } else {
                s.ball(r, x, 0.10, z, c.main, sy: 0.86, from: 0.5, to: 1, seg: 28)
                for i in 0..<6 { s.at(x, 0.10, z, yaw: Float(i) * .pi / 3 + 0.25) { s.at(0, r * 0.34, r * 0.90, pitch: -0.40) { s.disc(r * 0.17, 0.014, 0, 0, -0.004, c.second, seg: 14); s.disc(r * 0.12, 0.020, 0, 0, -0.004, c.window, seg: 14) } } }
                s.cyl(r * 0.28, 0.03, x, 0.10 + r * 0.80, z, c.accent, seg: 16)
            }
        }
        dome(-0.56, -0.04, 0.32, true)
        dome(0.26, -0.10, 0.26, false)
        s.at(-0.13, 0.10, -0.07) { for k in 0..<5 { s.at(-0.12 + Float(k) * 0.06, 0, 0, yaw: .pi / 2) { s.disc(0.085, 0.045, 0, 0.0, -0.022, k % 2 == 0 ? c.main : c.main.shade(-0.14), seg: 16) } } }
        s.at(0.30, 0.035, 0.18) { let b = s.block(0.18, 0.17, 0.16, 0, 0, 0, c.main, bevel: 0.016); s.face(b) { s.box(0.11, 0.13, 0.012, 0, 0.008, 0, c.accent, bevel: 0); s.box(0.055, 0.045, 0.018, 0, 0.075, 0, c.window, bevel: 0) } }
        // 太陽能板與天線
        for (i, z) in [Float(-0.20), 0.14].enumerated() {
            s.cyl(0.010, 0.17, 0.72, 0.035, z, c.steel, seg: 6)
            s.at(0.72, 0.215, z, yaw: 0.0, pitch: 0.55) { s.box(0.32, 0.012, 0.21, 0, 0, 0, c.steel, bevel: 0); for a in 0..<4 { for b in 0..<2 { s.box(0.068, 0.015, 0.090, -0.114 + Float(a) * 0.076, 0, -0.049 + Float(b) * 0.098, IslePaint(0.16, 0.30, 0.66, finish: .gloss), bevel: 0) } } }
            if i == 0 { s.at(0.26, 0.10 + 0.235, -0.10, pitch: 0.5) { s.lathe([(0.01, 0), (0.06, 0.02), (0.085, 0.055)], 0, 0, 0, c.main, seg: 16); s.lathe([(0.080, 0.056), (0.055, 0.026), (0, 0.006)], 0, 0, 0, c.stone, seg: 16); s.cyl(0.004, 0.08, 0, 0, 0, c.accent, seg: 4) } }
        }
        s.flag(-0.90, 0.035, 0.34, c.white, c.accent, h: 0.30)
        IsleScenery.rock(s, 0.05, 0.56, 0.05, 0.36, IslePaint(0.66, 0.68, 0.76))
    }

    private static func planetarium(_ s: IsleSculptor, _ c: IslePalette) {
        s.setLoop(6)
        s.pad(.square, c.stone.shade(0.1))
        let b = s.block(1.40, 0.34, 1.20, 0, 0.035, -0.14, c.main, bevel: 0.02)
        s.face(b) {
            s.box(0.66, 0.27, 0.03, 0, 0, 0, c.second, bevel: 0)
            s.slidingDoor(c, 0, 0.34, 0.20, frame: c.accent)
            s.at(0, 0, 0.016) { s.sign(0, 0.208, 0.54, 0.055, c.second.shade(-0.3), c.lit(c.accent, day: 0.3), strokes: 7) }
            for x in [Float(-0.52), 0.52] { s.box(0.24, 0.22, 0.012, x, 0.06, 0, c.second, bevel: 0); s.star(0.065, x, 0.17, 0.008, c.lit(c.accent, day: 0.3), thick: 0.006) }
        }
        s.windows(b, c, cols: 4, w: 0.14, h: 0.16, base: 0.09, .arch, sides: [.right, .left, .back], frame: c.second)
        s.box(1.48, 0.035, 1.28, 0, b.top, -0.14, c.second, bevel: 0.008)
        s.cyl(0.52, 0.12, 0, b.top + 0.030, -0.14, c.main, seg: 36)
        for i in 0..<16 { s.at(0, b.top + 0.05, -0.14, yaw: Float(i) / 16 * 2 * .pi) { s.at(0, 0, 0.518) { s.box(0.07, 0.07, 0.008, 0, 0, 0, c.window, bevel: 0) } } }
        // 圓頂：深藍夜空加星座
        let y = b.top + 0.15, r: Float = 0.50, night = c.second.finished(.gloss)
        s.ball(r, 0, y, -0.14, night, from: 0.5, to: 1, seg: 36)
        let sky: [(Float, Float)] = [(0.3, 0.5), (0.6, 0.75), (0.95, 0.62), (1.25, 0.88), (1.55, 0.55), (2.2, 0.7), (2.6, 0.42), (3.1, 0.85), (3.8, 0.5), (4.3, 0.75), (4.9, 0.45), (5.4, 0.8), (5.9, 0.55), (0.1, 1.05), (2.0, 1.1), (4.0, 1.1)]
        let points = sky.map { p in V3(cos(p.0) * cos(p.1), sin(p.1), sin(p.0) * cos(p.1)) * (r + 0.002) + V3(0, y, -0.14) }
        for p in points { s.ball(0.016, p.x, p.y, p.z, c.lit(c.accent, day: 0.5), seg: 6) }
        for (i, j) in [(0, 1), (1, 2), (2, 3), (3, 4), (5, 6), (8, 9), (9, 10), (11, 12)] { s.rod(points[i], points[j], 0.0035, c.accent, seg: 4) }
        // 土星裝置藝術
        s.cyl(0.13, 0.06, 0.66, 0.035, 0.74, c.second, seg: 18)
        s.cyl(0.012, 0.16, 0.66, 0.09, 0.74, c.steel, seg: 7)
        s.at(0.66, 0.34, 0.74, roll: 0.35) { s.ball(0.11, 0, 0, 0, IslePaint(0.95, 0.72, 0.45), seg: 18); s.ring(0.168, 0.014, 0, 0, 0, c.accent, flat: true, seg: 28); s.ring(0.196, 0.008, 0, 0, 0, c.pink, flat: true, seg: 28) }
        // 小行星軌道儀
        s.cyl(0.11, 0.05, -0.66, 0.035, 0.74, c.main, seg: 16)
        s.cyl(0.010, 0.20, -0.66, 0.08, 0.74, c.gold, seg: 6)
        s.ball(0.050, -0.66, 0.30, 0.74, c.lit(c.gold.finished(.matte), day: 0.4), seg: 12)
        s.moving(.spinY(symmetry: 3), -0.66, 0.30, 0.74) { for i in 0..<3 { s.at(0, 0, 0, yaw: Float(i) * 2.0944) { s.rod(V3(0.04, 0, 0), V3(0.15, 0.02, 0), 0.004, c.gold, seg: 4); s.ball(0.024, 0.16, 0.022, 0, c.second, seg: 9) } } }
        s.box(0.50, 0.006, 0.34, 0, 0.035, 0.70, c.second, bevel: 0)
        for i in 0..<5 { s.ball(0.014, -0.18 + Float(i) * 0.09, 0.042, 0.60 + Float(i % 2) * 0.16, c.accent, sy: 0.3, seg: 6) }
        for x in [Float(-0.34), 0.34] { s.lamp(c, x, 0.035, 0.90, h: 0.26) }
    }

    private static func starlightExpress(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.quad, IslePaint(0.44, 0.44, 0.62))
        // 鋪滿星塵的軌道
        for i in 0..<30 { s.box(0.050, 0.016, 0.34, -1.88 + Float(i) * 0.1297, 0.030, 0.13, c.darkWood, bevel: 0) }
        for z in [Float(0.02), 0.24] { s.box(3.90, 0.022, 0.020, 0, 0.044, z, c.steel, bevel: 0) }
        let y: Float = 0.066, tz: Float = 0.13
        func wheels(_ xs: [Float], _ r: Float) { for x in xs { for side in [Float(-1), 1] { s.disc(r, 0.022, x, y + r, tz + side * 0.115 + (side > 0 ? 0 : -0.022), c.vermilion, seg: 14); s.disc(r * 0.45, 0.028, x, y + r, tz + side * 0.115 + (side > 0 ? 0 : -0.028), c.accent, seg: 10) } } }
        // 車頭朝右
        wheels([0.98, 1.16, 1.34], 0.072); wheels([1.54, 1.66], 0.045)
        s.box(1.00, 0.05, 0.22, 1.26, y + 0.07, tz, c.ink, bevel: 0.006)
        s.rod(V3(1.02, 0.25 + y, tz), V3(1.70, 0.25 + y, tz), 0.118, c.main, seg: 20)
        for x in [Float(1.16), 1.34, 1.52] { s.at(x, 0.25 + y, tz, yaw: .pi / 2) { s.disc(0.122, 0.018, 0, 0, -0.009, c.accent, seg: 20) } }
        s.at(1.70, 0.25 + y, tz, yaw: .pi / 2) { s.disc(0.105, 0.016, 0, 0, 0, c.accent, seg: 18); s.disc(0.085, 0.022, 0, 0, 0, c.ink, seg: 18); s.star(0.055, 0, 0, 0.022, c.lit(c.accent, day: 0.3), thick: 0.008) }
        s.cone(0.034, 0.048, 0.14, 1.58, 0.36 + y, tz, c.ink, seg: 12)
        s.cyl(0.054, 0.016, 1.58, 0.495 + y, tz, c.accent, seg: 12)
        s.smoke(1.58, 0.62, tz)
        s.ball(0.050, 1.32, 0.36 + y, tz, c.accent, from: 0.5, to: 1, seg: 12)
        s.prism([(tz - 0.12, y + 0.05), (tz + 0.12, y + 0.05), (tz + 0.06, y + 0.11), (tz - 0.06, y + 0.11)], from: 1.74, to: 1.80, c.vermilion)
        let cab = s.block(0.26, 0.34, 0.27, 0.94, y + 0.09, tz, c.main)
        s.windows(cab, c, cols: 1, w: 0.13, h: 0.11, base: 0.18, .plain, sides: [.front, .back], frame: c.accent)
        s.box(0.34, 0.024, 0.33, 0.94, cab.top, tz, c.accent, bevel: 0.008)
        for side in [Float(-1), 1] { s.rod(V3(0.98, y + 0.07, tz + side * 0.145), V3(1.36, y + 0.07, tz + side * 0.145), 0.010, c.steel, seg: 5) }
        // 兩節車廂
        for x in [Float(0.28), -0.62] {
            s.box(0.10, 0.03, 0.05, x + 0.44, y + 0.08, tz, c.iron, bevel: 0)
            wheels([x - 0.28, x - 0.16, x + 0.16, x + 0.28], 0.045)
            let car = s.block(0.80, 0.27, 0.27, x, y + 0.075, tz, c.main)
            for side in [IsleSide.front, .back] { s.face(car, side) { s.box(0.80, 0.040, 0.006, 0, 0.035, 0, c.accent, bevel: 0); for k in 0..<5 { s.window(c, -0.30 + Float(k) * 0.15, 0.10, 0.10, 0.11, .plain, frame: c.accent) } } }
            for side in [IsleSide.left, .right] { s.face(car, side) { s.box(0.11, 0.21, 0.012, 0, 0.01, 0, c.accent, bevel: 0); s.box(0.07, 0.08, 0.018, 0, 0.12, 0, c.window, bevel: 0) } }
            s.prism([(tz - 0.15, car.top), (tz + 0.15, car.top), (tz + 0.10, car.top + 0.055), (tz, car.top + 0.072), (tz - 0.10, car.top + 0.055)], from: x - 0.42, to: x + 0.42, c.second)
            for k in 0..<3 { s.box(0.07, 0.025, 0.05, x - 0.24 + Float(k) * 0.24, car.top + 0.064, tz, c.accent, bevel: 0) }
        }
        // 月台
        let p = s.block(2.60, 0.09, 0.28, -0.55, 0.030, -0.28, c.second.shade(-0.06))
        s.box(2.60, 0.005, 0.03, -0.55, p.top, -0.17, c.gold, bevel: 0)
        for x in [Float(-1.64), -1.00, -0.36, 0.28] { s.cyl(0.014, 0.42, x, p.top, -0.33, c.accent, seg: 7); s.rod(V3(x, p.top + 0.34, -0.33), V3(x, p.top + 0.41, -0.22), 0.007, c.accent) }
        s.at(-0.68, p.top + 0.41, -0.29, pitch: 0.12) { s.box(2.20, 0.022, 0.28, 0, 0, 0, c.main, bevel: 0.004); for i in 0..<12 { s.box(0.02, 0.026, 0.28, -1.04 + Float(i) * 0.19, 0, 0, c.main.shade(0.2), bevel: 0) } }
        for i in 0..<10 { s.ball(0.014, -1.64 + Float(i) * 0.213, p.top + 0.384, -0.155, c.bulb, seg: 6) }
        s.at(-0.68, p.top + 0.17, -0.37) { s.box(0.42, 0.13, 0.016, 0, 0, 0, c.main, bevel: 0); s.at(0, 0, 0.004) { s.sign(0, 0.01, 0.40, 0.11, c.main, c.white, strokes: 5) } }
        for x in [Float(-0.86), -0.50] { s.cyl(0.008, 0.18, x, p.top, -0.37, c.iron, seg: 5) }
        for x in [Float(-1.30), 0.0] { s.bench(c, x, p.top, -0.28, w: 0.26, c.wood) }
        // 站鐘與星星樹
        s.cyl(0.012, 0.40, 0.58, p.top, -0.28, c.iron, seg: 6)
        s.at(0.58, p.top + 0.45, -0.28) { s.disc(0.070, 0.04, 0, 0, -0.02, c.accent, seg: 18); s.disc(0.056, 0.046, 0, 0, -0.023, c.white, seg: 18); for z in [Float(0.025)] { s.box(0.008, 0.045, 0.004, 0, 0, z, c.ink, bevel: 0); s.box(0.034, 0.008, 0.004, 0.014, -0.004, z, c.ink, bevel: 0) } }
        for (x, z, h) in [(Float(-1.84), Float(-0.34), Float(0.40)), (1.10, -0.34, 0.34), (1.44, -0.30, 0.46), (1.80, -0.34, 0.36)] { s.cyl(0.008, h, x, 0.035, z, c.steel, seg: 5); s.star(0.085, x, h + 0.09, z, c.lit(c.accent, day: 0.4), thick: 0.022) }
    }

    private static func launchPad(_ s: IsleSculptor, _ c: IslePalette) {
        s.pad(.square, c.stone.shade(0.05))
        s.cyl(0.58, 0.06, -0.14, 0.032, -0.10, c.slate, seg: 8)
        s.ring(0.50, 0.012, -0.14, 0.092, -0.10, c.gold, flat: true, seg: 32)
        s.cyl(0.24, 0.05, -0.14, 0.090, -0.10, c.ink, seg: 20)
        // 火箭
        s.at(-0.14, 0.24, -0.10) {
            for i in 0..<4 { s.at(0, 0, 0, yaw: Float(i) * .pi / 2 + .pi / 4) { s.prism([(0.13, 0.02), (0.30, -0.10), (0.30, 0.02), (0.15, 0.34)], from: -0.014, to: 0.014, c.second) } }
            s.cone(0.10, 0.075, 0.09, 0, -0.09, 0, c.ink, seg: 18)
            s.lathe([(0.12, 0), (0.168, 0.16), (0.180, 0.42), (0.165, 0.72), (0.120, 0.98), (0.060, 1.16), (0.012, 1.26)], 0, 0, 0, c.main, seg: 30)
            s.lathe([(0.124, 0.965), (0.063, 1.158), (0.014, 1.266)], 0, 0, 0, c.second, seg: 30)
            s.lathe([(0.1835, 0.30), (0.1845, 0.38)], 0, 0, 0, c.second, seg: 30)
            s.cyl(0.006, 0.09, 0, 1.25, 0, c.steel, seg: 5)
            for (yaw, y) in [(Float(0.55), Float(0.66)), (0.55, 0.47), (2.4, 0.66), (4.0, 0.66)] { s.at(0, y, 0, yaw: yaw) { s.at(0, 0, 0.162) { s.disc(0.058, 0.022, 0, 0, 0, c.accent, seg: 18); s.disc(0.042, 0.028, 0, 0, 0, c.window, seg: 18) } } }
        }
        for i in 0..<4 { let a = Float(i) * .pi / 2; s.rod(V3(-0.14 + cos(a) * 0.30, 0.09, -0.10 + sin(a) * 0.30), V3(-0.14 + cos(a) * 0.16, 0.36, -0.10 + sin(a) * 0.16), 0.016, c.steel) }
        // 發射塔
        let tx: Float = 0.46, tz: Float = -0.16
        for (x, z) in [(Float(-0.10), Float(-0.10)), (0.10, -0.10), (-0.10, 0.10), (0.10, 0.10)] { s.box(0.024, 1.34, 0.024, tx + x, 0.035, tz + z, c.second, bevel: 0) }
        for lvl in 0..<8 {
            let y: Float = 0.10 + Float(lvl) * 0.17
            s.box(0.22, 0.014, 0.22, tx, y, tz, c.second.shade(lvl % 2 == 0 ? 0.2 : 0), bevel: 0)
            if lvl < 7 { for z in [Float(-0.10), 0.10] { s.rod(V3(tx - 0.10, y, tz + z), V3(tx + 0.10, y + 0.17, tz + z), 0.006, c.white, seg: 4) }; for x in [Float(-0.10), 0.10] { s.rod(V3(tx + x, y, tz + 0.10), V3(tx + x, y + 0.17, tz - 0.10), 0.006, c.white, seg: 4) } }
        }
        for y in [Float(0.62), 1.02] { s.box(0.34, 0.035, 0.06, tx - 0.24, y, tz + 0.04, c.accent, bevel: 0.004) }
        s.cyl(0.008, 0.12, tx, 1.29, tz, c.steel, seg: 5)
        s.ball(0.020, tx, 1.42, tz, c.lit(c.vermilion, day: 0.5), seg: 8)
        // 燃料槽與控制室
        for x in [Float(0.70), 0.84] { s.cyl(0.060, 0.26, x, 0.035, -0.74, c.main, seg: 16); s.ball(0.060, x, 0.295, -0.74, c.main, from: 0.5, to: 1, seg: 16); s.cyl(0.062, 0.03, x, 0.15, -0.74, c.second, seg: 16) }
        s.rod(V3(0.70, 0.08, -0.68), V3(0.10, 0.10, -0.22), 0.012, c.steel)
        let hut = s.block(0.50, 0.22, 0.28, 0.50, 0.035, 0.68, c.main)
        s.face(hut) { s.box(0.30, 0.09, 0.016, 0.06, 0.09, 0, c.window, bevel: 0); s.door(c, -0.17, 0.09, 0.16, c.second) }
        s.windows(hut, c, cols: 1, w: 0.14, h: 0.08, base: 0.10, .plain, sides: [.right, .left, .back])
        s.parapet(hut, c.second, floor: c.slate, h: 0.03)
        s.at(0.62, hut.top + 0.01, 0.66, pitch: 0.5) { s.lathe([(0.01, 0.02), (0.06, 0.04), (0.085, 0.075)], 0, 0, 0, c.white, seg: 14); s.lathe([(0.080, 0.076), (0.05, 0.046), (0, 0.030)], 0, 0, 0, c.stone, seg: 14) }
        s.cyl(0.010, 0.05, 0.62, hut.top, 0.66, c.steel, seg: 5)
        // 倒數看板
        for x in [Float(-0.76), -0.50] { s.box(0.018, 0.20, 0.018, x, 0.035, 0.74, c.iron, bevel: 0) }
        s.box(0.34, 0.16, 0.04, -0.63, 0.20, 0.74, c.ink, bevel: 0.005)
        s.at(-0.63, 0.20, 0.764) { let led = c.lit(c.second, day: 0.5); for (k, x) in [Float(-0.09), 0.0, 0.09].enumerated() { for (dx, dy, w, h) in [(Float(0), Float(0.125), Float(0.05), Float(0.012)), (0, 0.074, 0.05, 0.012), (0, 0.022, 0.05, 0.012), (0.022, 0.080, 0.011, 0.05)] { s.box(w, h, 0.006, x + dx, dy, 0, led, bevel: 0) }; if k != 1 { s.box(0.011, 0.05, 0.006, x + 0.022, 0.028, 0, led, bevel: 0) } else { s.box(0.011, 0.05, 0.006, x - 0.022, 0.028, 0, led, bevel: 0) } } }
        for (x, z) in [(Float(-0.84), Float(-0.80)), (-0.84, 0.30)] { s.cyl(0.012, 0.34, x, 0.035, z, c.steel, seg: 6); s.box(0.09, 0.06, 0.04, x, 0.37, z, c.bulb, bevel: 0.004) }
        for i in 0..<5 { s.box(0.06, 0.004, 0.14, -0.20 + Float(i) * 0.12, 0.035, 0.86, i % 2 == 0 ? c.gold.finished(.matte) : c.ink, bevel: 0) }
    }
}
