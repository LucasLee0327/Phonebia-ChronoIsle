import Foundation

/// 任意形狀的島嶼地形。先算出每一點離陸地多遠，再依距離切成草地、崖壁、沙灘與淺灘，
/// 所以海灣、環礁中央的潟湖都會自動長出來，不需要替每種形狀各刻一份模型。
public struct IsleCoast: Sendable {
    let shape: IsleShape
    private let seed: Int

    public init(_ shape: IsleShape) {
        self.shape = shape
        seed = IsleShape.allCases.firstIndex(of: shape) ?? 0
    }

    /// 到地塊邊緣的距離：海上為正、陸上為負。稍微起伏，海岸線才自然；最多偏 0.05，不會吃掉地塊。
    func distance(_ x: Float, _ z: Float) -> Float {
        func gap(_ cell: IsleTile) -> (outside: Float, dx: Float, dz: Float) {
            let dx = abs(x - Float(cell.x - 2)) - 0.5, dz = abs(z - Float(cell.y - 2)) - 0.5
            let ox = max(0, dx), oz = max(0, dz)
            return ((ox * ox + oz * oz).squareRoot(), dx, dz)
        }
        let outside = shape.cells.reduce(Float.greatestFiniteMagnitude) { min($0, gap($1).outside) }
        if outside > 0 {
            let phase = Float(seed)
            return max(0.001, outside + 0.05 * sin(x * 2.3 + phase) * cos(z * 2.1 - phase))
        }
        var inside = Float.greatestFiniteMagnitude
        for lx in -2...6 {
            for ly in -2...6 where !shape.contains(lx, ly) { inside = min(inside, gap(IsleTile(lx, ly)).outside) }
        }
        return -inside
    }

    struct Band {
        var from: Float
        var to: Float
        var yFrom: Float
        var yTo: Float
        var paint: IslePaint
        /// 岩石的凹凸程度。
        var rough: Float = 0
    }

    /// 把距離場切成一段一段的坡面。`below` 為真時朝下，用在浮空島的岩底。
    func surface(_ s: IsleSculptor, _ bands: [Band], step: Float, below: Bool = false) {
        guard let low = bands.map(\.from).min(), let high = bands.map(\.to).max() else { return }
        let half = 3.5 + max(0, high) + 0.2
        let count = Int((half * 2 / step).rounded(.up))
        let field = (0...count).map { i in
            (0...count).map { j in distance(-half + Float(i) * step, -half + Float(j) * step) }
        }
        typealias Point = (x: Float, z: Float, d: Float)
        func cut(_ polygon: [Point], at level: Float, keepAbove: Bool) -> [Point] {
            var out: [Point] = []
            for i in polygon.indices {
                let a = polygon[i], b = polygon[(i + 1) % polygon.count]
                let inA = keepAbove ? a.d >= level : a.d <= level, inB = keepAbove ? b.d >= level : b.d <= level
                if inA { out.append(a) }
                if inA != inB {
                    let t = (level - a.d) / (b.d - a.d)
                    out.append((a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t, level))
                }
            }
            return out
        }
        for i in 0..<count {
            for j in 0..<count {
                let x = -half + Float(i) * step, z = -half + Float(j) * step
                let a: Point = (x, z, field[i][j]), b: Point = (x, z + step, field[i][j + 1])
                let c: Point = (x + step, z + step, field[i + 1][j + 1]), d: Point = (x + step, z, field[i + 1][j])
                for corner in [[a, b, c], [a, c, d]] {
                    let ds = corner.map(\.d)
                    guard let near = ds.min(), let far = ds.max(), far >= low, near <= high else { continue }
                    for (index, band) in bands.enumerated() where far > band.from && near < band.to {
                        let piece = cut(cut(corner, at: band.from, keepAbove: true), at: band.to, keepAbove: false)
                        guard piece.count >= 3 else { continue }
                        let points = piece.map { p -> V3 in
                            let t = (p.d - band.from) / (band.to - band.from)
                            var y = band.yFrom + (band.yTo - band.yFrom) * t
                            if band.rough > 0 {
                                // 凹凸依位置決定，相鄰的面才接得起來；越靠邊緣越平
                                let wide: Float = sin(p.x * 3.1 + Float(seed)) * cos(p.z * 2.7)
                                let fine: Float = sin(p.x * 6.3 - p.z * 5.1)
                                let bump: Float = wide + 0.6 * fine
                                y += band.rough * bump * min(1, max(0, -p.d) * 2)
                            }
                            return V3(p.x, y, p.z)
                        }
                        let shade = band.rough > 0 ? (IsleScenery.noise(i * 3 + index, j * 5 + seed) - 0.5) * 0.14 : 0
                        s.polygon(below ? points.reversed() : points, band.paint.shade(shade))
                    }
                }
            }
        }
    }

    /// 沿著海岸、離地塊 `offset` 的裝飾位置。避開橋頭，每個位置附上外側方向。
    func shoreSpots(offset: Float) -> [ShoreSpot] {
        let sides: [(Int, Int)] = [(1, 0), (0, 1), (-1, 0), (0, -1)]
        var spots: [ShoreSpot] = []
        for cell in shape.cells {
            for (dx, dy) in sides where !shape.contains(cell.x + dx, cell.y + dy) {
                let slide: Float = (IsleScenery.noise(cell.x * 7 + dx, cell.y * 5 + dy + seed) - 0.5) * 0.5
                var x = Float(cell.x - 2), z = Float(cell.y - 2)
                x += dx == 0 ? slide : Float(dx) * (0.5 + offset)
                z += dy == 0 ? slide : Float(dy) * (0.5 + offset)
                // 轉角處可能離另一塊地太近
                guard distance(x, z) > offset - 0.1 else { continue }
                // 左右向的橋走 z = -1，前後向的橋走 x = 1
                if abs(z + 1) < 0.42 || abs(x - 1) < 0.42 { continue }
                spots.append(ShoreSpot(x: x, z: z, isBack: isBackmost(x, z)))
            }
        }
        return spots
    }

    /// 距離等於 `level` 的輪廓線，一小段一小段回傳。
    func contour(at level: Float, step: Float = 0.2) -> [(from: (x: Float, z: Float), to: (x: Float, z: Float))] {
        let half = 3.5 + level + 0.3
        let count = Int((half * 2 / step).rounded(.up))
        let field = (0...count).map { i in
            (0...count).map { j in distance(-half + Float(i) * step, -half + Float(j) * step) }
        }
        func point(_ i: Int, _ j: Int) -> V3 { V3(-half + Float(i) * step, field[i][j], -half + Float(j) * step) }
        var lines: [(from: (x: Float, z: Float), to: (x: Float, z: Float))] = []
        for i in 0..<count {
            for j in 0..<count {
                let a = point(i, j), b = point(i, j + 1), c = point(i + 1, j + 1), d = point(i + 1, j)
                for corner in [[a, b, c], [a, c, d]] {
                    var hits: [(x: Float, z: Float)] = []
                    for k in 0..<3 {
                        let p = corner[k], q = corner[(k + 1) % 3]
                        guard (p.y < level) != (q.y < level) else { continue }
                        let m = p + (q - p) * ((level - p.y) / (q.y - p.y))
                        hits.append((m.x, m.z))
                    }
                    if hits.count == 2 { lines.append((hits[0], hits[1])) }
                }
            }
        }
        return lines
    }

    struct ShoreSpot {
        let x: Float
        let z: Float
        /// 高的東西只能站在最後面：後方沒有建築，才不會前後顛倒。
        let isBack: Bool
    }

    private func isBackmost(_ x: Float, _ z: Float) -> Bool {
        for cell in shape.cells {
            let bx = Float(cell.x - 2), bz = Float(cell.y - 2)
            if bx + bz < x + z, abs((bx - bz) - (x - z)) < 1.3 { return false }
        }
        return true
    }

    /// 離海最遠的陸地中心，浮空島的岩錐長在這裡。
    func heart() -> (x: Float, z: Float, depth: Float) {
        var best: (x: Float, z: Float, depth: Float) = (0, 0, 0)
        for cell in shape.cells {
            let x = Float(cell.x - 2), z = Float(cell.y - 2)
            // 一樣深時選靠近正中央的
            let depth = -distance(x, z) - (abs(x) + abs(z)) * 0.001
            if depth > best.depth { best = (x, z, depth) }
        }
        return best
    }
}

extension IsleScenery {
    /// 擴建出來的 2.5D 島；主島仍用原本手工雕的 `seaIsland(time:)`。
    public static func seaIsland(shape: IsleShape, time: ResolvedTimeOfDay) -> IsleModel {
        guard shape != .square else { return seaIsland(time: time) }
        let s = IsleSculptor(), coast = IsleCoast(shape)
        let sand = IslePaint(0.97, 0.88, 0.67), grass = IslePaint(0.40, 0.68, 0.40)
        let shoal = { (alpha: Float) in IslePaint(0.42, 0.90, 0.90, alpha: alpha, glow: 0.12) }
        coast.surface(s, [
            .init(from: -9, to: 0.24, yFrom: -0.012, yTo: -0.012, paint: grass),
            .init(from: 0.24, to: 0.27, yFrom: -0.012, yTo: -0.07, paint: grass.shade(-0.10)),
            .init(from: 0.27, to: 0.31, yFrom: -0.07, yTo: -0.29, paint: IslePaint(0.60, 0.42, 0.30)),
            .init(from: 0.31, to: 0.68, yFrom: -0.29, yTo: -0.36, paint: sand),
            .init(from: 0.68, to: 0.80, yFrom: -0.36, yTo: -0.45, paint: sand.shade(-0.14)),
            .init(from: 0.80, to: 0.92, yFrom: -0.42, yTo: -0.42, paint: shoal(0.54)),
            .init(from: 0.92, to: 1.06, yFrom: -0.42, yTo: -0.42, paint: shoal(0.34)),
            .init(from: 1.06, to: 1.20, yFrom: -0.42, yTo: -0.42, paint: shoal(0.16)),
        ], step: 0.125)
        for cell in shape.cells {
            let paint = (cell.x + cell.y) % 2 == 0 ? IslePaint(0.52, 0.80, 0.50) : IslePaint(0.46, 0.74, 0.46)
            let x = Float(cell.x - 2), z = Float(cell.y - 2)
            s.box(0.965, 0.05, 0.965, x, -0.05, z, paint, bevel: 0.014)
            for k in 0..<3 {
                let dx = (noise(cell.x * 5 + cell.y, k) - 0.5) * 0.7, dz = (noise(cell.y * 7 + cell.x, k + 20) - 0.5) * 0.7
                s.cone(0.012, 0.001, 0.05, x + dx, 0, z + dz, paint.shade(-0.14), seg: 4)
                s.cone(0.010, 0.001, 0.036, x + dx + 0.025, 0, z + dz + 0.01, paint.shade(-0.08), seg: 4)
            }
        }
        for (i, spot) in coast.shoreSpots(offset: 0.52).enumerated() {
            let pick = noise(i, 71)
            if spot.isBack, pick < 0.42 {
                let k = 0.75 + noise(i, 72) * 0.3
                palm(s, spot.x, -0.31, spot.z, k, lean: V3(noise(i, 73) * 0.36 - 0.18, 0, noise(i, 74) * 0.24 - 0.18))
            } else if spot.isBack, pick < 0.56 {
                pine(s, spot.x, -0.30, spot.z, 0.75)
            } else if pick > 0.80 {
                rock(s, 0.07 + noise(i, 75) * 0.05, spot.x, -0.33, spot.z)
            } else if pick > 0.70 {
                let paint = IslePaint(hex: ["#FB923C", "#F9A8D4", "#FDE68A"][i % 3])
                for j in 0..<5 {
                    let a = Float(j) / 5 * 2 * .pi
                    s.ball(0.024, spot.x + cos(a) * 0.03, -0.325, spot.z + sin(a) * 0.03, paint, sy: 0.4, seg: 6)
                }
            }
        }
        return s.model
    }

    /// 擴建出來的 3D 浮空島；主島仍用原本手工雕的 `skyIsland(time:)`。
    public static func skyIsland(shape: IsleShape, time: ResolvedTimeOfDay) -> IsleModel {
        guard shape != .square else { return skyIsland(time: time) }
        let s = IsleSculptor(), coast = IsleCoast(shape)
        let grass = IslePaint(0.52, 0.79, 0.47), soil = IslePaint(0.58, 0.40, 0.28), stone = IslePaint(0.47, 0.52, 0.62)
        coast.surface(s, [
            .init(from: -9, to: 0.42, yFrom: -0.035, yTo: -0.035, paint: grass),
            .init(from: 0.42, to: 0.47, yFrom: -0.035, yTo: -0.13, paint: grass.shade(-0.14)),
        ], step: 0.15)
        // 岩底：越往島的中心越深，窄的地方自然比較薄
        coast.surface(s, [
            .init(from: 0.38, to: 0.47, yFrom: -0.34, yTo: -0.13, paint: soil.shade(0.08)),
            .init(from: 0.10, to: 0.38, yFrom: -0.72, yTo: -0.34, paint: soil.shade(-0.10)),
            .init(from: -0.40, to: 0.10, yFrom: -1.25, yTo: -0.72, paint: stone, rough: 0.12),
            .init(from: -1.20, to: -0.40, yFrom: -1.90, yTo: -1.25, paint: stone.shade(-0.14), rough: 0.12),
            .init(from: -4.00, to: -1.20, yFrom: -3.40, yTo: -1.90, paint: stone.shade(-0.28), rough: 0.12),
        ], step: 0.25, below: true)
        let core = coast.heart()
        crystal(s, core.x, core.depth > 1.2 ? -1.80 : -1.20, core.z, 0.17, 0.80, tilt: 0.05, yaw: 0)
        crystal(s, core.x + 0.34, -1.10, core.z + 0.24, 0.11, 0.56, tilt: -0.35, yaw: 0.7)
        crystal(s, core.x - 0.36, -1.10, core.z + 0.28, 0.10, 0.50, tilt: -0.35, yaw: -0.8)

        let y: Float = -0.04, blossom = IslePaint(0.98, 0.70, 0.80), green = IslePaint(0.42, 0.70, 0.40)
        for (i, spot) in coast.shoreSpots(offset: 0.24).enumerated() {
            let pick = noise(i, 81)
            if spot.isBack, pick < 0.30 {
                roundTree(s, spot.x, y, spot.z, 0.85 + noise(i, 82) * 0.3, i % 2 == 0 ? green : blossom)
            } else if spot.isBack, pick < 0.55 {
                pine(s, spot.x, y, spot.z, 0.75 + noise(i, 83) * 0.25)
            } else if pick < 0.68 {
                rock(s, 0.07 + noise(i, 84) * 0.03, spot.x, y, spot.z)
            } else if pick < 0.84 {
                flowers(s, spot.x, y, spot.z, IslePaint(hex: ["#F9A8D4", "#FDE68A", "#C4B5FD", "#FDBA74"][i % 4]))
            } else if pick < 0.93 {
                lantern(s, spot.x, y, spot.z, time)
            }
        }
        return s.model
    }
}
