import Foundation

/// 板塊上的風景：樹林、岩石、花圃、田地與噴泉。每種都剛好待在一格裡，原點在格子中央。
extension IsleScenery {
    static func grove(_ s: IsleSculptor, _ biome: IsleBiome, _ colors: IsleBiomeColors, _ seed: Int) {
        func roll(_ k: Int) -> Float { noise(seed, k) }
        // 一大兩小，位置略有變化
        let spots: [(x: Float, z: Float, k: Float)] = [
            (-0.16 + roll(1) * 0.08, -0.14 + roll(2) * 0.08, 1.05 + roll(3) * 0.2),
            (0.22 - roll(4) * 0.08, 0.06 + roll(5) * 0.12, 0.78 + roll(6) * 0.15),
            (-0.18 + roll(7) * 0.16, 0.25 - roll(8) * 0.06, 0.55 + roll(9) * 0.15),
        ]
        for (i, spot) in spots.enumerated() {
            let (x, z, k) = spot
            switch biome {
            case .meadow:
                let green = IslePaint(0.38, 0.68, 0.38)
                if i == 1, roll(10) > 0.5 { pine(s, x, 0, z, k) } else { roundTree(s, x, 0, z, k, green.shade(Float(i) * 0.08)) }
            case .sakura:
                roundTree(s, x, 0, z, k, [IslePaint(0.99, 0.72, 0.82), IslePaint(1.0, 0.82, 0.88), IslePaint(0.96, 0.62, 0.76)][(i + seed) % 3])
            case .autumn:
                roundTree(s, x, 0, z, k, [IslePaint(0.93, 0.45, 0.20), IslePaint(0.97, 0.68, 0.22), IslePaint(0.84, 0.28, 0.20)][(i + seed) % 3])
            case .lavender:
                poplar(s, x, 0, z, k)
            case .snow:
                snowPine(s, x, 0, z, k)
            case .desert:
                if i == 0 { palm(s, x, 0, z, 0.75, lean: V3(0.12, 0, 0.06)) } else { cactus(s, x, 0, z, k) }
            case .moss:
                cedar(s, x, 0, z, k)
            case .tropic:
                if i == 2 { shrub(s, x, z, colors, seed) } else { palm(s, x * 0.7, 0, z * 0.7, k * 0.8, lean: V3(i == 0 ? -0.10 : 0.12, 0, 0.08)) }
            case .harvest:
                fruitTree(s, x, 0, z, k, [IslePaint(0.92, 0.26, 0.22), IslePaint(0.99, 0.66, 0.16)][seed % 2])
            case .stone:
                if i == 0 { poplar(s, x, 0, z, k) } else { roundTree(s, x, 0, z, k * 0.9, IslePaint(0.44, 0.64, 0.36).shade(Float(i) * 0.06)) }
            }
        }
        // 腳邊的落葉、花瓣或蘑菇
        for i in 0..<5 {
            let x = (roll(i + 20) - 0.5) * 0.86, z = (roll(i + 30) - 0.5) * 0.86
            s.ball(0.016, x, 0.006, z, colors.blooms[i % colors.blooms.count], sy: 0.5, seg: 5)
        }
    }

    private static func shrub(_ s: IsleSculptor, _ x: Float, _ z: Float, _ colors: IsleBiomeColors, _ seed: Int) {
        let leaf = colors.grass.shade(-0.24)
        s.ball(0.11, x, 0.07, z, leaf, sy: 0.85, seg: 9)
        s.ball(0.08, x + 0.10, 0.05, z + 0.03, leaf.shade(0.10), sy: 0.85, seg: 8)
        for i in 0..<4 {
            s.ball(0.018, x + (noise(seed, i + 40) - 0.5) * 0.16, 0.15, z + (noise(seed, i + 44) - 0.5) * 0.14, colors.blooms[i % colors.blooms.count], seg: 6)
        }
    }

    private static func poplar(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let leaf = IslePaint(0.30, 0.55, 0.36)
        s.cyl(0.024 * k, 0.10 * k, x, y, z, IslePaint(0.46, 0.33, 0.23), seg: 6)
        s.ball(0.095 * k, x, y + 0.30 * k, z, leaf, sy: 2.5, seg: 9)
        s.ball(0.060 * k, x + 0.02 * k, y + 0.40 * k, z + 0.03 * k, leaf.shade(0.14), sy: 2.1, seg: 8)
    }

    private static func snowPine(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let leaf = IslePaint(0.26, 0.48, 0.44), snow = IslePaint(0.97, 0.98, 1.0)
        s.cyl(0.026 * k, 0.12 * k, x, y, z, IslePaint(0.42, 0.32, 0.26), seg: 6)
        for j in 0..<3 {
            let f = Float(j), r = (0.17 - f * 0.040) * k, base = y + (0.10 + f * 0.135) * k
            s.cone(r, r * 0.42, 0.13 * k, x, base, z, leaf.shade(f * 0.08), seg: 9)
            s.cone(r * 0.62, 0.006, 0.12 * k, x, base + 0.085 * k, z, snow, seg: 9)
        }
    }

    private static func cactus(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let skin = IslePaint(0.40, 0.66, 0.42)
        s.cyl(0.048 * k, 0.34 * k, x, y, z, skin, seg: 9)
        s.ball(0.048 * k, x, y + 0.34 * k, z, skin, seg: 9)
        for (side, h) in [(Float(-1), Float(0.14)), (1, 0.20)] {
            let ax = x + side * 0.095 * k
            s.rod(V3(x, y + h * k, z), V3(ax, y + h * k, z), 0.028 * k, skin.shade(-0.08), seg: 7)
            s.cyl(0.028 * k, 0.11 * k, ax, y + h * k, z, skin, seg: 7)
            s.ball(0.030 * k, ax, y + (h + 0.11) * k, z, skin.shade(0.10), seg: 7)
        }
        s.ball(0.026 * k, x, y + 0.385 * k, z, IslePaint(0.98, 0.45, 0.58), seg: 7)
    }

    private static func cedar(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        let leaf = IslePaint(0.22, 0.46, 0.34)
        s.cyl(0.030 * k, 0.22 * k, x, y, z, IslePaint(0.50, 0.34, 0.25), seg: 7)
        for j in 0..<4 {
            let f = Float(j)
            s.cone((0.155 - f * 0.030) * k, 0.02 * k, 0.17 * k, x, y + (0.18 + f * 0.105) * k, z, leaf.shade(f * 0.09), seg: 9)
        }
    }

    private static func fruitTree(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ fruit: IslePaint) {
        roundTree(s, x, y, z, k, IslePaint(0.42, 0.68, 0.34))
        for i in 0..<6 {
            let a = Float(i) * 1.05 + x * 3, up: Float = i % 2 == 0 ? 0.34 : 0.44
            s.ball(0.024 * k, x + cos(a) * 0.155 * k, y + up * k, z + sin(a) * 0.155 * k, fruit, seg: 6)
        }
    }

    static func boulders(_ s: IsleSculptor, _ biome: IsleBiome, _ colors: IsleBiomeColors, _ seed: Int) {
        func roll(_ k: Int) -> Float { noise(seed, k) }
        let cap = biome == .snow ? IslePaint(0.97, 0.98, 1.0) : colors.grass.shade(-0.10)
        for (i, r) in [Float(0.20), 0.13, 0.09].enumerated() {
            let x: Float = [-0.08, 0.20, -0.02][i] + (roll(i) - 0.5) * 0.1, z: Float = [-0.08, 0.10, 0.27][i] + (roll(i + 4) - 0.5) * 0.08
            let size = r * (0.85 + roll(i + 8) * 0.3)
            s.at(x, 0, z, yaw: roll(i + 12) * 3) {
                s.ball(size, 0, size * 0.42, 0, colors.rock.shade((roll(i + 16) - 0.5) * 0.16), sy: 0.9, seg: 7)
                if i < 2, biome != .desert, biome != .tropic { s.ball(size * 0.72, 0, size * 0.86, 0, cap, sy: 0.62, seg: 7) }
            }
        }
        s.ball(0.035, 0.30, 0.012, -0.22, colors.rock.shade(-0.1), seg: 6)
        s.ball(0.028, -0.30, 0.010, 0.16, colors.rock.shade(0.1), seg: 6)
    }

    static func flowerBed(_ s: IsleSculptor, _ colors: IsleBiomeColors, _ seed: Int) {
        let leaf = colors.grass.shade(-0.26)
        for i in 0..<16 {
            let x = (Float(i % 4) - 1.5) * 0.22 + (noise(seed, i) - 0.5) * 0.14, z = (Float(i / 4) - 1.5) * 0.22 + (noise(seed, i + 20) - 0.5) * 0.14
            let h = 0.05 + noise(seed, i + 40) * 0.05, paint = colors.blooms[(i + seed + i / 5) % colors.blooms.count]
            s.cyl(0.006, h, x, 0, z, leaf, seg: 4)
            s.ball(0.040, x, h + 0.010, z, paint, sy: 0.62, seg: 7)
            s.ball(0.015, x, h + 0.032, z, paint.shade(-0.28), seg: 5)
            s.ball(0.048, x + 0.03, 0.012, z + 0.02, leaf.shade(Float(i % 3) * 0.06), sy: 0.7, seg: 6)
        }
    }

    static func crops(_ s: IsleSculptor, _ biome: IsleBiome, _ colors: IsleBiomeColors, turn: Int) {
        // 整片田的畦要朝同一個方向，跟著板塊一起轉
        s.at(0, 0, 0, yaw: Float(turn) * .pi / 2) {
            let soil = colors.soil
            switch biome {
            case .moss:
                // 水田
                s.box(1.0, 0.035, 1.0, 0, 0, 0, soil.shade(0.06), bevel: 0.004)
                s.box(0.90, 0.004, 0.90, 0, 0.035, 0, IslePaint(0.62, 0.84, 0.90, glow: 0.10, finish: .gloss), bevel: 0)
                for i in 0..<5 {
                    for j in 0..<5 {
                        let x = (Float(i) - 2) * 0.17, z = (Float(j) - 2) * 0.17
                        for lean in [Float(-0.02), 0.02] {
                            s.cone(0.014, 0.001, 0.095, x + lean, 0.035, z + lean * 0.5, IslePaint(0.52, 0.80, 0.34).shade(lean * 5), seg: 4)
                        }
                    }
                }
            case .lavender:
                for row in 0..<4 {
                    let z = (Float(row) - 1.5) * 0.25
                    s.box(1.0, 0.022, 0.15, 0, 0, z, soil.shade(0.10), bevel: 0.006)
                    for i in 0..<7 {
                        let x = (Float(i) - 3) / 7, tone = noise(row * 9 + i, 5)
                        s.ball(0.062, x, 0.055, z, IslePaint(0.46, 0.62, 0.42), sy: 0.75, seg: 7)
                        s.cone(0.050, 0.010, 0.085, x, 0.075, z, IslePaint(0.60, 0.45, 0.88).shade(tone * 0.28), seg: 7)
                    }
                }
            default:
                // 麥田
                for row in 0..<5 {
                    let z = (Float(row) - 2) * 0.20
                    s.box(1.0, 0.018, 0.13, 0, 0, z, soil.shade(0.14), bevel: 0.004)
                    for i in 0..<8 {
                        let x = (Float(i) - 3.5) / 8, tone = noise(row * 11 + i, 6), h = 0.12 + tone * 0.035
                        s.cone(0.020, 0.012, h, x, 0.01, z, IslePaint(0.86, 0.70, 0.30).shade(tone * 0.14), seg: 5)
                        s.ball(0.025, x + 0.008, h + 0.022, z, IslePaint(0.97, 0.80, 0.34).shade(tone * 0.2), sy: 1.5, seg: 5)
                    }
                }
            }
        }
    }

    static func fountain(_ s: IsleSculptor, _ colors: IsleBiomeColors, _ time: ResolvedTimeOfDay) {
        let stone = IslePaint(0.93, 0.91, 0.87), water = colors.water.shade(0.15).glowing(time.isLit ? 0.40 : 0.15)
        s.lathe([(0.34, 0), (0.36, 0.03), (0.34, 0.10), (0.37, 0.12), (0.31, 0.12), (0.30, 0.085)], 0, 0.016, 0, stone, seg: 20)
        s.cyl(0.305, 0.004, 0, 0.100, 0, water, seg: 20)
        s.lathe([(0.075, 0), (0.045, 0.06), (0.040, 0.16), (0.16, 0.22), (0.17, 0.235), (0.145, 0.235), (0.13, 0.215)], 0, 0.10, 0, stone.shade(-0.04), seg: 16)
        s.cyl(0.135, 0.004, 0, 0.318, 0, water, seg: 16)
        s.lathe([(0.030, 0), (0.022, 0.08), (0.07, 0.115), (0.055, 0.12)], 0, 0.32, 0, stone, seg: 12)
        s.ball(0.034, 0, 0.455, 0, water.shade(0.3), seg: 9)
        let drop = water.shade(0.45)
        for i in 0..<8 {
            let a = Float(i) / 8 * 2 * .pi
            s.rod(V3(cos(a) * 0.155, 0.325, sin(a) * 0.155), V3(cos(a) * 0.205, 0.105, sin(a) * 0.205), 0.008, drop, seg: 5)
            if i % 2 == 0 { s.rod(V3(cos(a) * 0.060, 0.43, sin(a) * 0.060), V3(cos(a) * 0.095, 0.322, sin(a) * 0.095), 0.006, drop, seg: 5) }
        }
    }
}
