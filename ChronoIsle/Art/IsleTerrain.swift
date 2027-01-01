import Foundation

/// 島嶼底下是海還是天空。
public enum IsleSetting: String, Sendable {
    case sea, sky
}

/// 生態的配色。
struct IsleBiomeColors {
    let grass: IslePaint
    let soil: IslePaint
    let rock: IslePaint
    let water: IslePaint
    let road: IslePaint
    let blooms: [IslePaint]

    init(_ biome: IsleBiome) {
        func hex(_ list: String...) -> [IslePaint] { list.map { IslePaint(hex: $0) } }
        let gray = IslePaint(0.66, 0.68, 0.72), brown = IslePaint(0.60, 0.42, 0.30)
        let blue = IslePaint(0.34, 0.74, 0.90, glow: 0.10, finish: .gloss)
        let cobble = IslePaint(0.87, 0.81, 0.70)
        switch biome {
        case .meadow:
            (grass, soil, rock, water, road) = (IslePaint(0.52, 0.79, 0.46), brown, gray, blue, cobble)
            blooms = hex("#F9A8D4", "#FDE68A", "#FFFFFF", "#C4B5FD")
        case .sakura:
            (grass, soil, rock, water, road) = (IslePaint(0.62, 0.82, 0.52), brown, gray, blue, IslePaint(0.90, 0.84, 0.80))
            blooms = hex("#FBCFE8", "#F9A8D4", "#FFFFFF", "#F472B6")
        case .autumn:
            (grass, soil, rock, water, road) = (IslePaint(0.85, 0.77, 0.45), IslePaint(0.56, 0.37, 0.25), gray, blue, IslePaint(0.84, 0.74, 0.60))
            blooms = hex("#FB923C", "#FBBF24", "#EF4444", "#FDE68A")
        case .lavender:
            (grass, soil, rock, water, road) = (IslePaint(0.60, 0.78, 0.52), brown, gray, blue, IslePaint(0.90, 0.84, 0.76))
            blooms = hex("#A78BFA", "#C4B5FD", "#8B5CF6", "#FDE68A")
        case .snow:
            (grass, soil, rock, water, road) = (IslePaint(0.92, 0.95, 0.98), IslePaint(0.52, 0.50, 0.54), IslePaint(0.60, 0.65, 0.74), IslePaint(0.70, 0.89, 0.97, glow: 0.10, finish: .gloss), IslePaint(0.74, 0.77, 0.83))
            blooms = hex("#BFDBFE", "#FFFFFF", "#FCA5A5", "#DDD6FE")
        case .desert:
            (grass, soil, rock, water, road) = (IslePaint(0.94, 0.82, 0.58), IslePaint(0.80, 0.58, 0.38), IslePaint(0.82, 0.62, 0.46), IslePaint(0.26, 0.78, 0.82, glow: 0.10, finish: .gloss), IslePaint(0.86, 0.70, 0.50))
            blooms = hex("#FB7185", "#FDE68A", "#FDBA74", "#F0ABFC")
        case .moss:
            (grass, soil, rock, water, road) = (IslePaint(0.44, 0.69, 0.42), IslePaint(0.48, 0.36, 0.27), IslePaint(0.56, 0.62, 0.60), IslePaint(0.36, 0.70, 0.78, glow: 0.10, finish: .gloss), IslePaint(0.78, 0.77, 0.70))
            blooms = hex("#FFFFFF", "#BBF7D0", "#93C5FD", "#C4B5FD")
        case .tropic:
            (grass, soil, rock, water, road) = (IslePaint(0.58, 0.83, 0.44), IslePaint(0.74, 0.56, 0.38), IslePaint(0.74, 0.70, 0.64), IslePaint(0.26, 0.82, 0.86, glow: 0.12, finish: .gloss), IslePaint(0.95, 0.88, 0.72))
            blooms = hex("#FB7185", "#FDE047", "#F472B6", "#FB923C")
        case .harvest:
            (grass, soil, rock, water, road) = (IslePaint(0.68, 0.79, 0.42), brown, gray, blue, IslePaint(0.86, 0.76, 0.58))
            blooms = hex("#FDE047", "#FB923C", "#FFFFFF", "#F87171")
        case .stone:
            (grass, soil, rock, water, road) = (IslePaint(0.60, 0.77, 0.50), IslePaint(0.56, 0.48, 0.42), IslePaint(0.72, 0.72, 0.74), blue, IslePaint(0.84, 0.80, 0.74))
            blooms = hex("#FCA5A5", "#FDE68A", "#FFFFFF", "#F9A8D4")
        }
    }
}

/// 一塊板塊的地面：草地、道路、河流、高台、田地，以及面向大海（或天空）那側的海岸。
/// 相鄰板塊會讀彼此邊上的格子，所以道路、河岸與高台接起來沒有縫。
/// 座標以板塊中心為原點，地面 y = 0。
struct IsleTerrain {
    let land: IsleLand
    let map: IsleGroundMap
    let time: ResolvedTimeOfDay
    private let colors: IsleBiomeColors
    /// 周圍 3×3 塊有沒有開墾，中央是自己。
    private let owned: [Bool]
    static let half = Float(IslePlate.span) / 2

    init(_ land: IsleLand, in map: IsleGroundMap, time: ResolvedTimeOfDay) {
        self.land = land
        self.map = map
        self.time = time
        colors = IsleBiomeColors(land.plate.biome)
        owned = (0..<9).map { map.owns(IslePlot(land.plot.x + $0 % 3 - 1, land.plot.y + $0 / 3 - 1)) }
    }

    // MARK: - 查詢

    private func cell(_ lx: Int, _ ly: Int) -> IslePlate.Cell? { map.cell(land.plot.tile(lx, ly)) }
    private func level(_ lx: Int, _ ly: Int) -> Int { cell(lx, ly)?.level ?? 0 }
    private func isOwned(_ i: Int, _ j: Int) -> Bool { owned[(j + 1) * 3 + i + 1] }
    private static func height(_ level: Int) -> Float { Float(level) * IsleGeometry.levelHeight }

    /// 外觀完全由這個字串決定，位置不同但看起來一樣的板塊可以共用圖片。
    var artKey: String {
        var ring = ""
        let low = IslePlate.localRange.lowerBound - 1, high = IslePlate.localRange.upperBound + 1
        for k in low...high {
            for (x, y) in [(k, low), (k, high), (low, k), (high, k)] {
                guard let cell = cell(x, y) else { ring += "-"; continue }
                ring += "\(cell.ground.rawValue)\(cell.level)"
            }
        }
        let around = [(1, 0), (0, 1), (-1, 0), (0, -1)].map { side -> String in
            map.land(at: land.plot.tile(2 + side.0 * 7, 2 + side.1 * 7))?.plate.biome.rawValue ?? "-"
        }
        return "\(land.plate.rawValue)|\(land.turn)|\((land.plot.x + land.plot.y) & 1)|\(ring)|\(around.joined(separator: ","))|\(time.rawValue)"
    }

    /// 到岸邊的距離：島外為正、島內為負。起伏的週期剛好是一塊板塊，接起來才連續。
    func distance(_ x: Float, _ z: Float) -> Float {
        var outside: Float = 99, inside: Float = 99
        for j in -1...1 {
            for i in -1...1 {
                let dx = max(0, abs(x - Float(i) * 7) - Self.half), dz = max(0, abs(z - Float(j) * 7) - Self.half)
                let gap = (dx * dx + dz * dz).squareRoot()
                if isOwned(i, j) { outside = min(outside, gap) } else { inside = min(inside, gap) }
            }
        }
        guard outside > 0 else { return -inside }
        let wave = 2 * Float.pi / 7
        let ripple: Float = sin(x * wave * 3 + 0.6) * cos(z * wave * 2 - 0.9) + 0.5 * sin((x + z) * wave * 5)
        return max(0.001, outside + 0.05 * ripple * min(1, outside * 4))
    }

    private enum Share { case mine, edge, other }

    /// 這個島外的點歸哪一塊畫；同一段海岸只會畫一次。`edge` 是別塊的、但緊貼著自己的海岸。
    private func share(_ x: Float, _ z: Float) -> Share {
        var best: (gap: Float, i: Int, j: Int) = (99, 0, 0), own: Float = 99
        for j in -1...1 {
            for i in -1...1 where isOwned(i, j) {
                let dx = max(0, abs(x - Float(i) * 7) - Self.half), dz = max(0, abs(z - Float(j) * 7) - Self.half)
                let gap = (dx * dx + dz * dz).squareRoot()
                if gap < best.gap - 0.0001 { best = (gap, i, j) }
                if i == 0, j == 0 { own = gap }
            }
        }
        if best.i == 0, best.j == 0 { return .mine }
        return own - best.gap < 0.03 ? .edge : .other
    }

    // MARK: - 模型

    /// 整塊板塊。`tall` 為假時不含樹與噴泉：2.5D 的高物件要和建築一起排前後順序，另外畫。
    func model(_ setting: IsleSetting, tall: Bool) -> IsleModel {
        let s = IsleSculptor()
        for ly in IslePlate.localRange {
            for lx in IslePlate.localRange {
                guard let here = cell(lx, ly) else { continue }
                s.at(Float(lx - 2), 0, Float(ly - 2)) { sculptCell(s, lx, ly, here, tall: tall, overdraw: setting == .sea) }
            }
        }
        if owned.contains(false) { shore(s, setting) }
        if setting == .sky { underside(s) }
        return s.model
    }

    /// 2.5D 需要單獨排序的一格：高台，或上面站著樹。原點在格子中央的地面。
    func standalone(_ tile: IsleTile) -> IsleModel {
        let s = IsleSculptor()
        if let here = cell(tile.localX, tile.localY) { sculptCell(s, tile.localX, tile.localY, here, tall: true, overdraw: true) }
        return s.model
    }

    /// 後面有比較低的格子，就可能遮住站在那裡的東西，得和建築一起排序。
    static func needsSorting(_ tile: IsleTile, in map: IsleGroundMap) -> Bool {
        guard let here = map.cell(tile) else { return false }
        if here.ground == .grove || here.ground == .fountain { return true }
        guard here.level > 0 else { return false }
        for (dx, dy) in [(-1, 0), (0, -1), (-1, -1)] {
            let back = IsleTile(tile.x + dx, tile.y + dy)
            if map.owns(back.plot), map.level(back) < here.level { return true }
        }
        return false
    }

    // MARK: - 一格

    private func sculptCell(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ here: IslePlate.Cell, tall: Bool, overdraw: Bool) {
        let y = Self.height(here.level)
        let seed = (lx + 1) + (ly + 1) * 7 + (land.turn * 49)
        if here.level > 0 { cliff(s, lx, ly, here.level, seed, allSides: !overdraw) }
        s.at(0, y, 0) {
            surface(s, lx, ly, here, seed, overdraw: overdraw)
            switch here.ground {
            case .grass: tufts(s, seed, lx, ly)
            case .paved: break
            case .road: road(s, lx, ly, here, seed)
            case .bridge: bridge(s, lx, ly)
            case .stairs: stairs(s, lx, ly, here, seed)
            case .water: waterLife(s, seed)
            case .grove:
                if tall { IsleScenery.grove(s, land.plate.biome, colors, seed) }
            case .rock: IsleScenery.boulders(s, land.plate.biome, colors, seed)
            case .flowers: IsleScenery.flowerBed(s, colors, seed)
            case .crops: IsleScenery.crops(s, land.plate.biome, colors, turn: land.turn)
            case .fountain:
                road(s, lx, ly, here, seed)
                if tall { IsleScenery.fountain(s, colors, time) }
            }
        }
    }

    /// 草色在兩種生態交界處慢慢過渡，不會像兩塊拼布。
    private func grass(_ lx: Int, _ ly: Int, _ x: Float, _ z: Float) -> IslePaint {
        let checker: Float = (land.plot.x * 7 + land.plot.y * 7 + lx + ly) & 1 == 0 ? 0.045 : -0.035
        var paint = colors.grass
        // 每邊各看鄰居的顏色
        let wx = Float(lx - 2) + x, wz = Float(ly - 2) + z
        for (dx, dy) in [(1, 0), (0, 1), (-1, 0), (0, -1)] {
            let reach: Float = Self.half - (Float(dx) * wx + Float(dy) * wz)
            guard reach < 1.5, let next = map.land(at: land.plot.tile(2 + dx * 7, 2 + dy * 7)), next.plate.biome != land.plate.biome else { continue }
            let grain: Float = IsleScenery.noise(Int((wx + 4) * 8), Int((wz + 4) * 8)) - 0.5
            let amount: Float = 0.5 - reach / 3 + grain * 0.22
            let step = (max(0, min(0.5, amount)) * 8).rounded() / 8
            paint = paint.mixed(IsleBiomeColors(next.plate.biome).grass, step)
        }
        return paint.shade(checker)
    }

    private func isWater(_ lx: Int, _ ly: Int) -> Bool {
        if let cell = cell(lx, ly) { return cell.ground.isWater }
        // 島外：岸邊是水，就讓河道一路開到海裡
        let range = IslePlate.localRange
        let nx = min(range.upperBound, max(range.lowerBound, lx)), ny = min(range.upperBound, max(range.lowerBound, ly))
        return cell(nx, ny)?.ground.isWater ?? false
    }

    /// 0 = 岸上、1 = 水中央；把格子角角融成圓潤的河岸。
    private func wetness(_ lx: Int, _ ly: Int, _ x: Float, _ z: Float) -> Float {
        let ix = x < 0 ? -1 : 0, iz = z < 0 ? -1 : 0
        let tx = x - Float(ix), tz = z - Float(iz)
        func wet(_ i: Int, _ j: Int) -> Float { isWater(lx + ix + i, ly + iz + j) ? 1 : 0 }
        let near: Float = wet(0, 0) * (1 - tx) + wet(1, 0) * tx
        let far: Float = wet(0, 1) * (1 - tx) + wet(1, 1) * tx
        return near * (1 - tz) + far * tz
    }

    private func surface(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ here: IslePlate.Cell, _ seed: Int, overdraw: Bool) {
        // 2.5D 一塊一張圖，邊緣多畫一點點蓋住接縫
        func rim(_ dx: Int, _ dy: Int) -> Float {
            let edge = lx + dx < -1 || lx + dx > 5 || ly + dy < -1 || ly + dy > 5
            if edge, cell(lx + dx, ly + dy) == nil { return 0.515 }
            return overdraw && (edge || here.level > 0) ? 0.53 : 0.5
        }
        let x0 = -rim(-1, 0), x1 = rim(1, 0), z0 = -rim(0, -1), z1 = rim(0, 1)
        let nearWater = here.level == 0 && (-1...1).contains { j in (-1...1).contains { i in isWater(lx + i, ly + j) } }
        if nearWater {
            shoreline(s, lx, ly, (x0, x1, z0, z1))
            return
        }
        if here.ground == .paved {
            let stone = colors.road
            // 灰縫和旁邊的草地一樣高，石板略微凸起；灰縫低於草地的話，交界會露出一條縫
            quad(s, x0, x1, z0, z1, 0, stone.shade(-0.22))
            for k in 0..<4 {
                let px = Float(k % 2) * 0.5 - 0.25, pz = Float(k / 2) * 0.5 - 0.25
                let tone = (IsleScenery.noise(seed, k + 60) - 0.5) * 0.14
                s.box(0.47, 0.02, 0.47, px, -0.008, pz, stone.shade(tone), bevel: 0.008)
            }
            return
        }
        let isBorder = lx <= 0 || ly <= 0 || lx >= 4 || ly >= 4
        let blends = isBorder && [(1, 0), (0, 1), (-1, 0), (0, -1)].contains { dx, dy in
            guard let next = map.land(at: land.plot.tile(2 + dx * 7, 2 + dy * 7)) else { return false }
            return next.plate.biome != land.plate.biome && (dx * (lx - 2) + dy * (ly - 2)) >= 2
        }
        guard blends else {
            quad(s, x0, x1, z0, z1, 0, grass(lx, ly, 0, 0))
            return
        }
        for i in 0..<4 {
            for j in 0..<4 {
                let a = Float(i) * 0.25 - 0.5, b = Float(j) * 0.25 - 0.5
                quad(
                    s, i == 0 ? x0 : a, i == 3 ? x1 : a + 0.25, j == 0 ? z0 : b, j == 3 ? z1 : b + 0.25, 0,
                    grass(lx, ly, a + 0.125, b + 0.125)
                )
            }
        }
    }

    private func quad(_ s: IsleSculptor, _ x0: Float, _ x1: Float, _ z0: Float, _ z1: Float, _ y: Float, _ paint: IslePaint) {
        s.polygon([V3(x0, y, z0), V3(x0, y, z1), V3(x1, y, z1), V3(x1, y, z0)], paint)
    }

    /// 河岸：草地、沙邊、淺水、深水。
    private func shoreline(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ span: (Float, Float, Float, Float)) {
        let sand = IslePaint(0.95, 0.87, 0.68).mixed(colors.grass, 0.25), water = colors.water
        let bands: [IsleBand] = [
            .init(from: -9, to: 0.50, yFrom: 0, yTo: 0, paint: grass(lx, ly, 0, 0)),
            .init(from: 0.50, to: 0.56, yFrom: 0, yTo: -0.03, paint: sand),
            .init(from: 0.56, to: 0.64, yFrom: -0.03, yTo: -0.075, paint: sand.shade(-0.14)),
            .init(from: 0.64, to: 0.72, yFrom: -0.075, yTo: -0.075, paint: water.shade(0.42)),
            .init(from: 0.72, to: 9, yFrom: -0.075, yTo: -0.075, paint: water),
        ]
        let n = 8
        func line(_ i: Int, _ low: Float, _ high: Float) -> Float { i == 0 ? low : i == n ? high : Float(i) / Float(n) - 0.5 }
        for i in 0..<n {
            for j in 0..<n {
                let xa = line(i, span.0, span.1), xb = line(i + 1, span.0, span.1)
                let za = line(j, span.2, span.3), zb = line(j + 1, span.2, span.3)
                func point(_ x: Float, _ z: Float) -> IsleBand.Point { (x, z, wetness(lx, ly, x, z)) }
                IsleBand.slice(s, [point(xa, za), point(xa, zb), point(xb, zb), point(xb, za)], bands)
            }
        }
    }

    private func cliff(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ level: Int, _ seed: Int, allSides: Bool) {
        let rock = colors.rock.mixed(colors.soil, 0.55), lip = colors.grass.shade(-0.16)
        for (k, side) in [(1, 0), (0, 1), (-1, 0), (0, -1)].enumerated() {
            let (dx, dy) = side
            // 2.5D 看不到背面；單獨畫一格時還會從旁邊透出來
            guard allSides || k < 2 else { continue }
            let below = cell(lx + dx, ly + dy).map { $0.level } ?? 0
            guard below < level else { continue }
            let drop = Self.height(level - below), top = Self.height(level)
            // 面朝 (dx, dy) 的牆，轉到本地座標裡的 +z
            s.at(0, 0, 0, yaw: Float(k == 0 ? 1 : k == 1 ? 0 : k == 2 ? 3 : 2) * .pi / 2) {
                // 草皮垂下一點點，邊緣有大小不一的石塊
                wall(s, -0.5, 0.5, top - drop, top, 0.5, rock.shade(-0.12))
                for i in 0..<4 {
                    let w = 0.25 as Float, x = Float(i) * w - 0.375
                    let hang = 0.045 + IsleScenery.noise(seed * 5 + k, i) * 0.05
                    s.box(w, hang, 0.024, x, top - hang, 0.505, i % 2 == 0 ? lip : lip.shade(0.08), bevel: 0)
                    let high = drop * (0.30 + IsleScenery.noise(seed * 3 + k, i + 9) * 0.28)
                    s.box(w * 0.86, high, 0.03, x, top - drop, 0.50, rock.shade((IsleScenery.noise(seed + k, i + 40) - 0.4) * 0.3), bevel: 0.008)
                }
            }
        }
    }

    private func wall(_ s: IsleSculptor, _ x0: Float, _ x1: Float, _ y0: Float, _ y1: Float, _ z: Float, _ paint: IslePaint) {
        s.polygon([V3(x0, y0, z), V3(x1, y0, z), V3(x1, y1, z), V3(x0, y1, z)], paint)
    }

    private func tufts(_ s: IsleSculptor, _ seed: Int, _ lx: Int, _ ly: Int) {
        // 只長在格子邊上：3D 裡才不會從建築的地基穿出來
        let paint = grass(lx, ly, 0, 0)
        for k in 0..<3 {
            let along = IsleScenery.noise(seed, k) - 0.5, side: Float = IsleScenery.noise(seed, k + 11) < 0.5 ? -0.47 : 0.47
            let x = k % 2 == 0 ? along * 0.9 : side, z = k % 2 == 0 ? side : along * 0.9
            s.cone(0.013, 0.001, 0.055, x, 0, z, paint.shade(-0.16), seg: 4)
            s.cone(0.011, 0.001, 0.040, x + 0.02, 0, z + 0.01, paint.shade(-0.08), seg: 4)
            if IsleScenery.noise(seed, k + 23) > 0.72 {
                s.ball(0.016, x - 0.03, 0.03, z, colors.blooms[k % colors.blooms.count], seg: 5)
            }
        }
    }

    // MARK: - 道路

    /// 這格的路往哪幾個方向接：右前、左前、左後、右後。
    private func links(_ lx: Int, _ ly: Int, _ here: IslePlate.Cell) -> [Bool] {
        [(1, 0), (0, 1), (-1, 0), (0, -1)].map { dx, dy in
            guard let next = cell(lx + dx, ly + dy) else { return true }
            guard next.ground.isPath else { return false }
            // 差一層的地方要有石階才走得過去
            return next.level == here.level
                || next.level == here.level + 1 && here.ground == .stairs
                || next.level == here.level - 1 && next.ground == .stairs
        }
    }

    private static let roadHalf: Float = 0.29

    private func road(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ here: IslePlate.Cell, _ seed: Int) {
        let open = links(lx, ly, here), paint = colors.road
        let r = Self.roadHalf, edge = paint.shade(-0.24)
        let plaza = here.ground == .fountain
        let core: Float = plaza ? 0.47 : r
        // 路緣
        s.cyl(core + 0.035, 0.0085, 0, 0, 0, edge, seg: plaza ? 20 : 14)
        for (k, isOpen) in open.enumerated() where isOpen {
            s.at(0, 0, 0, yaw: [Float.pi / 2, 0, -Float.pi / 2, Float.pi][k]) {
                s.box((r + 0.035) * 2, 0.008, 0.52, 0, 0, 0.26, edge, bevel: 0)
                // 一排排錯縫的石板
                for row in 0..<3 {
                    let z = 0.085 + Float(row) * 0.167, shift: Float = row % 2 == 0 ? 0 : 0.5
                    guard z > core * 0.55 else { continue }
                    for col in 0..<3 {
                        let w = r * 2 / 3
                        var x0 = -r + (Float(col) - shift) * w, x1 = x0 + w
                        if col == 2, shift > 0 { x1 = r }
                        x0 = max(-r, x0)
                        x1 = min(r, x1)
                        let tone = (IsleScenery.noise(seed * 4 + k, row * 3 + col) - 0.45) * 0.20
                        s.box(x1 - x0 - 0.014, 0.016, 0.153, (x0 + x1) / 2, 0, z, paint.shade(tone), bevel: 0.005)
                    }
                }
            }
        }
        guard !plaza else { return }
        s.cyl(0.13, 0.0185, 0, 0, 0, paint.shade(0.10), seg: 10)
        for k in 0..<6 {
            let a = Float(k) / 6 * 2 * .pi + 0.3
            s.at(cos(a) * 0.20, 0, sin(a) * 0.20, yaw: -a) {
                s.box(0.11, 0.0172, 0.17, 0, 0, 0, paint.shade((IsleScenery.noise(seed, k + 30) - 0.5) * 0.2), bevel: 0.005)
            }
        }
        // 直路旁隔一段放一盞燈
        if seed % 3 == 0, !(open[0] && open[1]) {
            IsleScenery.lantern(s, 0.41, 0, 0.41, time)
        }
    }

    private func bridge(_ s: IsleSculptor, _ lx: Int, _ ly: Int) {
        let alongX = [(1, 0), (-1, 0)].contains { cell(lx + $0.0, ly + $0.1)?.ground.isPath ?? true }
        let stone = colors.road.shade(-0.04), rail = colors.road.shade(0.16)
        func arch(_ t: Float) -> Float { 0.015 + 0.10 * (1 - t * t) }
        s.at(0, 0, 0, yaw: alongX ? .pi / 2 : 0) {
            let count = 9
            for i in 0..<count {
                let t = (Float(i) + 0.5) / Float(count) * 2 - 1, d = 1 / Float(count)
                s.box(0.64, 0.05, d * 1.02, 0, arch(t) - 0.035, t * 0.5, stone.shade(i % 2 == 0 ? 0.05 : -0.05), bevel: 0.004)
                for x in [Float(-0.31), 0.31] {
                    s.box(0.045, 0.085, d * 1.02, x, arch(t) + 0.012, t * 0.5, rail, bevel: 0.006)
                }
            }
            for x in [Float(-0.31), 0.31] {
                for z in [Float(-0.47), 0.47] {
                    s.box(0.075, 0.16, 0.075, x, 0, z, rail.shade(-0.08), bevel: 0.01)
                    s.ball(0.032, x, 0.18, z, IslePaint(1.0, 0.86, 0.52, glow: max(0.2, Float(time.windowGlowStrength))), seg: 8)
                }
                // 拱洞的暗面，從側面看得出是橋
                s.box(0.02, 0.05, 0.50, x * 0.98, -0.055, 0, stone.shade(-0.45), bevel: 0)
            }
        }
    }

    private func stairs(_ s: IsleSculptor, _ lx: Int, _ ly: Int, _ here: IslePlate.Cell, _ seed: Int) {
        let sides = [(1, 0), (0, 1), (-1, 0), (0, -1)]
        guard let up = sides.firstIndex(where: { level(lx + $0.0, ly + $0.1) > here.level && (cell(lx + $0.0, ly + $0.1) != nil) }) else { return }
        // 優先接到上層的路，沒有路就接任何高的那一側
        let best = sides.firstIndex { side in
            guard let next = cell(lx + side.0, ly + side.1) else { return false }
            return next.level > here.level && next.ground.isPath
        } ?? up
        let paint = colors.road, rise = IsleGeometry.levelHeight, count = 6
        s.at(0, 0, 0, yaw: [Float.pi / 2, 0, -Float.pi / 2, Float.pi][best]) {
            // 階梯往 +z 走上去
            for i in 0..<count {
                let d = 0.84 / Float(count), z0 = -0.34 + Float(i) * d
                s.box(0.58, rise * Float(i + 1) / Float(count), 0.5 - z0, 0, 0, (z0 + 0.5) / 2, paint.shade(i % 2 == 0 ? 0.06 : -0.04), bevel: 0.004)
            }
            for x in [Float(-0.34), 0.34] {
                s.box(0.09, rise + 0.05, 0.14, x, 0, 0.43, paint.shade(-0.14), bevel: 0.01)
                s.box(0.09, rise * 0.62, 0.30, x, 0, 0.21, paint.shade(-0.14), bevel: 0.01)
                s.box(0.10, 0.10, 0.12, x, 0, -0.30, paint.shade(0.08), bevel: 0.01)
                s.ball(0.036, x, 0.13, -0.30, IslePaint(1.0, 0.86, 0.52, glow: max(0.2, Float(time.windowGlowStrength))), seg: 8)
            }
            s.box(0.60, 0.014, 0.18, 0, 0, -0.42, paint.shade(-0.08), bevel: 0.004)
        }
    }

    private func waterLife(_ s: IsleSculptor, _ seed: Int) {
        let y: Float = -0.075, pick = IsleScenery.noise(seed, 3)
        let shine = colors.water.shade(0.55)
        for k in 0..<2 {
            let x = (IsleScenery.noise(seed, k + 50) - 0.5) * 0.5, z = (IsleScenery.noise(seed, k + 52) - 0.5) * 0.5
            s.box(0.16, 0.004, 0.018, x, y, z, shine, bevel: 0)
        }
        switch land.plate.biome {
        case .snow:
            s.at(0.05, y, 0.0, yaw: pick * 3) {
                s.box(0.34, 0.006, 0.012, 0, 0, 0, shine.shade(0.3), bevel: 0)
                s.box(0.012, 0.006, 0.20, 0.08, 0, 0.08, shine.shade(0.3), bevel: 0)
            }
        default:
            guard pick > 0.35 else { return }
            let leaf = IslePaint(0.34, 0.66, 0.38)
            for k in 0..<3 {
                let x = (IsleScenery.noise(seed, k + 70) - 0.5) * 0.44, z = (IsleScenery.noise(seed, k + 75) - 0.5) * 0.44
                s.cyl(0.055 - Float(k) * 0.01, 0.010, x, y, z, leaf.shade(Float(k) * 0.08), seg: 9)
                if k == 0 {
                    s.ball(0.026, x, y + 0.03, z, colors.blooms[0], sy: 0.8, seg: 7)
                    s.ball(0.014, x, y + 0.048, z, colors.blooms[1], seg: 6)
                }
            }
        }
    }

    // MARK: - 海岸與崖底

    private func shore(_ s: IsleSculptor, _ setting: IsleSetting) {
        let grass = colors.grass.shade(-0.05), sand = IslePaint(0.97, 0.89, 0.69), snow = land.plate.biome == .snow
        func shoal(_ alpha: Float) -> IslePaint { IslePaint(0.42, 0.90, 0.90, alpha: alpha, glow: 0.12) }
        let beach = snow ? IslePaint(0.86, 0.90, 0.95) : sand
        let bands: [IsleBand]
        let step: Float
        switch setting {
        case .sea:
            step = 0.125
            bands = [
                .init(from: -9, to: 0.20, yFrom: -0.001, yTo: -0.008, paint: grass),
                .init(from: 0.20, to: 0.25, yFrom: -0.008, yTo: -0.07, paint: grass.shade(-0.14)),
                .init(from: 0.25, to: 0.31, yFrom: -0.07, yTo: -0.29, paint: colors.soil),
                .init(from: 0.31, to: 0.70, yFrom: -0.29, yTo: -0.36, paint: beach),
                .init(from: 0.70, to: 0.84, yFrom: -0.36, yTo: -0.45, paint: beach.shade(-0.14)),
                .init(from: 0.82, to: 0.96, yFrom: -0.42, yTo: -0.42, paint: shoal(0.56)),
                .init(from: 0.96, to: 1.16, yFrom: -0.42, yTo: -0.42, paint: shoal(0.36)),
                .init(from: 1.16, to: 1.40, yFrom: -0.42, yTo: -0.42, paint: shoal(0.17)),
            ]
        case .sky:
            step = 0.25
            bands = [
                .init(from: -9, to: 0.36, yFrom: -0.001, yTo: -0.02, paint: grass),
                .init(from: 0.36, to: 0.42, yFrom: -0.02, yTo: -0.13, paint: grass.shade(-0.16)),
            ]
        }
        let reach: Float = 1.75, count = Int(((Self.half + reach) * 2 / step).rounded())
        let start = -Self.half - reach
        for i in 0..<count {
            for j in 0..<count {
                let x = start + Float(i) * step, z = start + Float(j) * step
                let cx = x + step / 2, cz = z + step / 2
                if abs(cx) < Self.half, abs(cz) < Self.half { continue }
                let px = Int(((cx + Self.half) / 7).rounded(.down)), pz = Int(((cz + Self.half) / 7).rounded(.down))
                guard !isOwned(px, pz) else { continue }
                let owner = share(cx, cz)
                // 2.5D 一塊一張圖：接縫處多畫一小截沙灘；半透明的淺灘疊兩次會變深，不多畫
                guard owner == .mine || owner == .edge && setting == .sea else { continue }
                func point(_ x: Float, _ z: Float) -> IsleBand.Point { (x, z, distance(x, z)) }
                IsleBand.slice(
                    s, [point(x, z), point(x, z + step), point(x + step, z + step), point(x + step, z)],
                    owner == .mine ? bands : bands.filter { $0.paint.alpha > 0.999 }
                )
            }
        }
        for (k, side) in [(1, 0), (0, 1), (-1, 0), (0, -1)].enumerated() where !isOwned(side.0, side.1) {
            coastline(s, setting, k, side)
        }
    }

    /// 一整側海岸的碼頭、河口與點綴。`side` 是朝外的方向。
    private func coastline(_ s: IsleSculptor, _ setting: IsleSetting, _ k: Int, _ side: (Int, Int)) {
        let yaw = [Float.pi / 2, 0, -Float.pi / 2, Float.pi][k]
        // 高的東西只能站在最後面，才不會擋到前面的建築
        let isBack = side.0 < 0 || side.1 < 0
        for slot in IslePlate.localRange {
            let lx = side.0 > 0 ? 5 : side.0 < 0 ? -1 : slot, ly = side.1 > 0 ? 5 : side.1 < 0 ? -1 : slot
            guard let here = cell(lx, ly) else { continue }
            let seed = (lx + 1) * 13 + (ly + 1) * 7 + k * 101 + land.turn * 5
            s.at(Float(lx - 2), 0, Float(ly - 2), yaw: yaw) {
                if here.ground.isPath, here.ground != .bridge, slot == 2, here.level == 0 {
                    if setting == .sea { pier(s, seed) } else { lookout(s) }
                } else if here.ground.isWater {
                    // 轉到朝外的方向之後，本地 +x 是哪一格
                    let next = [(0, -1), (1, 0), (0, 1), (-1, 0)][k]
                    // 轉角的兩側都是水時用斜接，兩片水幕才連得起來（記成 1）
                    func reach(_ x: Int, _ y: Int) -> Float { !isWater(x, y) ? 0.25 : cell(x, y) == nil ? 1 : 0.5 }
                    outfall(s, setting, left: reach(lx - next.0, ly - next.1), right: reach(lx + next.0, ly + next.1))
                } else {
                    trim(s, setting, here, seed, isBack: isBack)
                }
            }
        }
    }

    /// 道路盡頭的木棧橋，往 +z 伸進海裡。
    private func pier(_ s: IsleSculptor, _ seed: Int) {
        let plank = IslePaint(0.74, 0.56, 0.38)
        for i in 0..<3 { s.box(0.50, 0.05, 0.12, 0, -0.07 - Float(i) * 0.055, 0.56 + Float(i) * 0.11, plank.shade(-0.1), bevel: 0.004) }
        for i in 0..<9 {
            s.box(0.50, 0.03, 0.128, 0, -0.235, 0.88 + Float(i) * 0.14, plank.shade(i % 2 == 0 ? 0.07 : -0.06), bevel: 0.004)
        }
        for z in [Float(1.05), 1.55, 2.02] {
            for x in [Float(-0.26), 0.26] { s.cyl(0.028, 0.30, x, -0.45, z, plank.shade(-0.3), seg: 7) }
        }
        IsleScenery.lantern(s, 0.20, -0.21, 1.98, time)
        // 繫在一旁的小艇
        s.at(-0.50, -0.43, 1.62, yaw: 0.12) {
            let hull = colors.blooms[seed % colors.blooms.count].mixed(IslePaint(0.86, 0.36, 0.32), 0.5)
            s.hip(0.20, 0.10, 0.52, 0, 0, 0, hull, topW: 1.25, topD: 1.12)
            s.box(0.20, 0.012, 0.50, 0, 0.094, 0, IslePaint(0.50, 0.34, 0.22), bevel: 0)
            for z in [Float(-0.10), 0.10] { s.box(0.21, 0.016, 0.05, 0, 0.106, z, plank, bevel: 0.002) }
        }
    }

    /// 浮空島道路盡頭的小觀景台。
    private func lookout(_ s: IsleSculptor) {
        let wood = IslePaint(0.78, 0.60, 0.42), rail = IslePaint(0.97, 0.93, 0.85)
        for i in 0..<5 { s.box(0.70, 0.035, 0.108, 0, -0.018, 0.56 + Float(i) * 0.11, wood.shade(i % 2 == 0 ? 0.08 : -0.06), bevel: 0.004) }
        for x in [Float(-0.32), 0.32] {
            for z in [Float(0.55), 0.78, 1.01] { s.box(0.035, 0.17, 0.035, x, 0.017, z, rail, bevel: 0.006) }
            s.box(0.024, 0.024, 0.48, x, 0.165, 0.78, rail, bevel: 0.006)
            s.rod(V3(x * 0.8, -0.02, 0.92), V3(x * 0.5, -0.42, 0.50), 0.022, wood.shade(-0.3), seg: 6)
        }
        for x in [Float(-0.11), 0.11] { s.box(0.035, 0.17, 0.035, x, 0.017, 1.01, rail, bevel: 0.006) }
        s.box(0.66, 0.024, 0.024, 0, 0.165, 1.01, rail, bevel: 0.006)
        IsleScenery.lantern(s, -0.25, 0.017, 0.93, time)
    }

    /// 河流出海：海島是淺淺的河口，浮空島是瀑布。
    private func outfall(_ s: IsleSculptor, _ setting: IsleSetting, left: Float, right: Float) {
        let water = colors.water, foam = IslePaint(0.94, 0.99, 1.0, glow: 0.25)
        let path: [(z: Float, y: Float)]
        switch setting {
        case .sea: path = [(0.47, 0.004), (0.84, 0.002), (0.91, -0.04), (0.95, -0.27), (1.22, -0.335), (1.44, -0.405)]
        case .sky: path = [(0.47, 0.004), (0.84, 0.002), (0.95, -0.05), (1.01, -0.25), (1.05, -0.85), (1.08, -1.60), (1.10, -2.40)]
        }
        func sheet(_ left: Float, _ right: Float, _ lift: Float, _ paint: IslePaint, from: Int = 0) {
            func edge(_ side: Float, _ z: Float) -> Float { side >= 1 ? z : side }
            for i in from..<(path.count - 1) {
                let a = path[i], b = path[i + 1]
                let front = [
                    V3(-edge(left, a.z), a.y + lift, a.z + lift), V3(-edge(left, b.z), b.y + lift, b.z + lift),
                    V3(edge(right, b.z), b.y + lift, b.z + lift), V3(edge(right, a.z), a.y + lift, a.z + lift),
                ]
                s.polygon(front, paint)
                if setting == .sky, i > 1 { s.polygon(front.reversed(), paint) }
            }
        }
        sheet(left, right, 0, setting == .sky ? water.faded(0.80).glowing(0.25) : water)
        for (x, w) in [(Float(-0.17), Float(0.05)), (0.02, 0.07), (0.18, 0.045)] {
            sheet(w / 2 - x, w / 2 + x, 0.010, foam.faded(0.72), from: setting == .sky ? 1 : 2)
        }
        for (x, isBank) in [(Float(-0.30), left < 0.4), (0.30, right < 0.4)] where isBank {
            IsleScenery.rock(s, 0.065, x, -0.01, 0.62, colors.rock)
        }
        if setting == .sea {
            for k in 0..<4 { s.ball(0.05, (Float(k) - 1.5) * 0.13, -0.40, 1.40 + Float(k % 2) * 0.05, foam, sy: 0.4, seg: 7) }
        }
    }

    private func trim(_ s: IsleSculptor, _ setting: IsleSetting, _ here: IslePlate.Cell, _ seed: Int, isBack: Bool) {
        func roll(_ k: Int) -> Float { IsleScenery.noise(seed, k) }
        let x = (roll(1) - 0.5) * 0.6, pick = roll(2)
        let snow = land.plate.biome == .snow
        switch setting {
        case .sea:
            let z: Float = 1.02, y: Float = -0.33
            if isBack, pick < 0.30, !snow {
                IsleScenery.palm(s, x, -0.32, z, 0.75 + roll(3) * 0.3, lean: V3(roll(4) * 0.36 - 0.18, 0, 0.10))
            } else if isBack, pick < 0.42 {
                IsleScenery.pine(s, x, -0.31, z - 0.06, 0.75)
            } else if pick > 0.84 {
                IsleScenery.rock(s, 0.07 + roll(5) * 0.06, x, y, z + 0.08, colors.rock)
            } else if pick > 0.76 {
                let paint = IslePaint(hex: ["#FB923C", "#F9A8D4", "#FDE68A"][seed % 3])
                for j in 0..<5 {
                    let a = Float(j) / 5 * 2 * .pi
                    s.ball(0.024, x + cos(a) * 0.03, y, z + sin(a) * 0.03, paint, sy: 0.4, seg: 6)
                }
            } else if pick > 0.64, !isBack, !snow {
                beachSet(s, x, z)
            }
        case .sky:
            let z: Float = 0.68
            // 垂下的藤蔓
            if roll(6) > 0.35 {
                let length = 0.18 + 0.36 * roll(7), vine = colors.grass.shade(-0.22)
                for j in 0..<4 {
                    s.ball(0.050 - Float(j) * 0.007, x + 0.2, -0.10 - length * Float(j) / 4, 0.90, vine.shade(Float(j) * -0.06), sy: 1.3, seg: 6)
                }
            }
            if pick < 0.24 {
                IsleScenery.rock(s, 0.06 + roll(5) * 0.04, x, -0.01, z, colors.rock)
            } else if pick < 0.56 {
                IsleScenery.flowers(s, x, -0.01, z, colors.blooms[seed % colors.blooms.count])
            } else if pick < 0.66, !snow {
                s.ball(0.085, x, 0.04, z, colors.grass.shade(-0.20), sy: 0.8, seg: 8)
                s.ball(0.060, x + 0.09, 0.03, z + 0.03, colors.grass.shade(-0.10), sy: 0.8, seg: 8)
            }
        }
    }

    /// 陽傘、浴巾。
    private func beachSet(_ s: IsleSculptor, _ x: Float, _ z: Float) {
        let y: Float = -0.335
        s.cyl(0.011, 0.34, x, y, z, IslePaint(0.97, 0.96, 0.93), seg: 6)
        let red = colors.blooms[0].mixed(IslePaint(0.95, 0.42, 0.44), 0.6), cream = IslePaint(0.99, 0.96, 0.90)
        let top = V3(x, y + 0.40, z)
        for g in 0..<8 {
            let a0 = Float(g) / 8 * 2 * .pi, a1 = Float(g + 1) / 8 * 2 * .pi
            let p = top + V3(cos(a0) * 0.20, -0.08, sin(a0) * 0.20), q = top + V3(cos(a1) * 0.20, -0.08, sin(a1) * 0.20)
            s.polygon([q, p, top], g % 2 == 0 ? red : cream)
            s.polygon([p, q, top], g % 2 == 0 ? red : cream)
        }
        s.box(0.15, 0.012, 0.30, x + 0.25, y, z, IslePaint(0.36, 0.72, 0.88), bevel: 0.002)
        s.box(0.155, 0.013, 0.05, x + 0.25, y, z, cream, bevel: 0)
    }

    /// 浮空島的岩底：離邊緣越遠越深。相鄰板塊共用同一個公式，底部也接得起來。
    private func underside(_ s: IsleSculptor) {
        let soil = colors.soil, stone = colors.rock.shade(-0.24)
        let bands: [IsleBand] = [
            .init(from: 0.34, to: 0.42, yFrom: -0.34, yTo: -0.13, paint: soil.shade(0.08)),
            .init(from: 0.06, to: 0.34, yFrom: -0.72, yTo: -0.34, paint: soil.shade(-0.10)),
            .init(from: -0.50, to: 0.06, yFrom: -1.25, yTo: -0.72, paint: stone, rough: 0.12),
            .init(from: -1.50, to: -0.50, yFrom: -1.95, yTo: -1.25, paint: stone.shade(-0.14), rough: 0.14),
            .init(from: -2.60, to: -1.50, yFrom: -2.60, yTo: -1.95, paint: stone.shade(-0.24), rough: 0.16),
            .init(from: -3.50, to: -2.60, yFrom: -3.10, yTo: -2.60, paint: stone.shade(-0.32), rough: 0.18),
            .init(from: -99, to: -3.50, yFrom: -3.10, yTo: -3.10, paint: stone.shade(-0.36), rough: 0.18),
        ]
        let step: Float = 0.25, count = Int(((Self.half + 0.75) * 2 / step).rounded()), start = -Self.half - 0.75
        for i in 0..<count {
            for j in 0..<count {
                let x = start + Float(i) * step, z = start + Float(j) * step
                let cx = x + step / 2, cz = z + step / 2
                if abs(cx) > Self.half || abs(cz) > Self.half {
                    let px = Int(((cx + Self.half) / 7).rounded(.down)), pz = Int(((cz + Self.half) / 7).rounded(.down))
                    guard !isOwned(px, pz), share(cx, cz) == .mine else { continue }
                }
                func point(_ x: Float, _ z: Float) -> IsleBand.Point { (x, z, distance(x, z)) }
                IsleBand.slice(s, [point(x, z), point(x, z + step), point(x + step, z + step), point(x + step, z)], bands, below: true)
            }
        }
        IsleScenery.crystal(s, 0.05, -2.75, 0.05, 0.20, 0.86, tilt: 0.05, yaw: 0)
        IsleScenery.crystal(s, 0.62, -2.35, 0.50, 0.13, 0.62, tilt: -0.35, yaw: 0.7)
        IsleScenery.crystal(s, -0.66, -2.35, 0.54, 0.12, 0.55, tilt: -0.35, yaw: -0.8)
    }

    /// 離岸 `level` 的海岸線，一小段一小段回傳；只含自己負責的那幾段。
    func contour(at level: Float, step: Float = 0.25) -> [(from: (x: Float, z: Float), to: (x: Float, z: Float))] {
        let reach: Float = 2, count = Int(((Self.half + reach) * 2 / step).rounded()), start = -Self.half - reach
        var lines: [(from: (x: Float, z: Float), to: (x: Float, z: Float))] = []
        for i in 0..<count {
            for j in 0..<count {
                let x = start + Float(i) * step, z = start + Float(j) * step
                if abs(x + step / 2) < Self.half, abs(z + step / 2) < Self.half { continue }
                guard share(x + step / 2, z + step / 2) == .mine else { continue }
                func point(_ x: Float, _ z: Float) -> V3 { V3(x, distance(x, z), z) }
                let a = point(x, z), b = point(x, z + step), c = point(x + step, z + step), d = point(x + step, z)
                for corner in [[a, b, c], [a, c, d]] {
                    var hits: [(x: Float, z: Float)] = []
                    for k in 0..<3 {
                        let p = corner[k], q = corner[(k + 1) % 3]
                        guard (p.y < level) != (q.y < level) else { continue }
                        let m: V3 = p + (q - p) * ((level - p.y) / (q.y - p.y))
                        hits.append((m.x, m.z))
                    }
                    if hits.count == 2 { lines.append((hits[0], hits[1])) }
                }
            }
        }
        return lines
    }

    /// 浮空島的瀑布出口（板塊座標）與朝向，3D 在這裡加水花。
    var falls: [(x: Float, z: Float, yaw: Float)] {
        var spots: [(x: Float, z: Float, yaw: Float)] = []
        for (k, side) in [(1, 0), (0, 1), (-1, 0), (0, -1)].enumerated() where !isOwned(side.0, side.1) {
            for slot in IslePlate.localRange {
                let lx = side.0 > 0 ? 5 : side.0 < 0 ? -1 : slot, ly = side.1 > 0 ? 5 : side.1 < 0 ? -1 : slot
                guard cell(lx, ly)?.ground.isWater ?? false else { continue }
                spots.append((Float(lx - 2) + Float(side.0) * 1.02, Float(ly - 2) + Float(side.1) * 1.02, [Float.pi / 2, 0, -Float.pi / 2, Float.pi][k]))
            }
        }
        return spots
    }
}

/// 依某個數值（離岸距離、水深）把地面切成一段一段的坡面。
struct IsleBand {
    typealias Point = (x: Float, z: Float, d: Float)
    var from: Float
    var to: Float
    var yFrom: Float
    var yTo: Float
    var paint: IslePaint
    /// 岩石的凹凸程度。
    var rough: Float = 0

    private static func cut(_ polygon: [Point], at level: Float, keepAbove: Bool) -> [Point] {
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

    private func lifted(_ p: Point) -> V3 {
        let t = min(1, max(0, (p.d - from) / (to - from)))
        var y = yFrom + (yTo - yFrom) * t
        if rough > 0 {
            // 凹凸依位置決定，週期是一塊板塊；越靠邊緣越平
            let wave = 2 * Float.pi / 7
            let wide: Float = sin(p.x * wave * 4 + 1) * cos(p.z * wave * 3)
            let fine: Float = sin(p.x * wave * 8 - p.z * wave * 6)
            y += rough * (wide + 0.6 * fine) * min(1, max(0, -p.d) * 2)
        }
        return V3(p.x, y, p.z)
    }

    /// 把一塊四邊形依各段切開後畫出來。`below` 為真時朝下。
    static func slice(_ s: IsleSculptor, _ quad: [Point], _ bands: [IsleBand], below: Bool = false) {
        // 整塊落在同一段就不必切成三角形
        let depths = quad.map(\.d)
        guard let low = depths.min(), let high = depths.max() else { return }
        if let whole = bands.first(where: { $0.from <= low && $0.to >= high && $0.yFrom == $0.yTo && $0.rough == 0 }) {
            let points = quad.map(whole.lifted)
            s.polygon(below ? points.reversed() : points, whole.paint)
            return
        }
        for corner in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]] {
            for (index, band) in bands.enumerated() where high > band.from && low < band.to {
                let piece = cut(cut(corner, at: band.from, keepAbove: true), at: band.to, keepAbove: false)
                guard piece.count >= 3 else { continue }
                let points = piece.map(band.lifted)
                let tone: Float = band.rough > 0 ? (IsleScenery.noise(Int(quad[0].x * 12) + index, Int(quad[0].z * 20)) - 0.5) * 0.14 : 0
                s.polygon(below ? points.reversed() : points, band.paint.shade(tone))
            }
        }
    }
}
