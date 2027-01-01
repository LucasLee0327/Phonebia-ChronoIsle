import Foundation

typealias IslePalette = IsleBlueprints.Palette

extension IslePalette {
    var cream: IslePaint { IslePaint(0.98, 0.93, 0.82) }
    var brick: IslePaint { IslePaint(0.74, 0.38, 0.30) }
    var ink: IslePaint { IslePaint(0.20, 0.21, 0.26) }
    var slate: IslePaint { IslePaint(0.34, 0.39, 0.47) }
    var tatami: IslePaint { IslePaint(0.80, 0.78, 0.52) }
    var sand: IslePaint { IslePaint(0.94, 0.84, 0.64) }
    var vermilion: IslePaint { IslePaint(0.86, 0.26, 0.20) }
    var water: IslePaint { IslePaint(0.34, 0.70, 0.82, finish: .gloss) }
    var deepWater: IslePaint { IslePaint(0.20, 0.52, 0.70, finish: .gloss) }
    var snow: IslePaint { IslePaint(0.95, 0.97, 1.0) }
    var steel: IslePaint { IslePaint(0.72, 0.77, 0.83, finish: .metal) }
    var soil: IslePaint { IslePaint(0.50, 0.36, 0.26) }
    var pink: IslePaint { IslePaint(0.98, 0.70, 0.80) }
    var paper: IslePaint { lit(IslePaint(1.0, 0.92, 0.72), day: 0.18) }
    var glass: IslePaint { IslePaint(0.66, 0.88, 0.96, alpha: 0.34, finish: .gloss) }
    /// 燈泡、路燈。
    var bulb: IslePaint { lit(IslePaint(1, 0.88, 0.55), day: 0.35) }
}

enum IsleSide: CaseIterable {
    case front, right, back, left

    var yaw: Float {
        switch self {
        case .front: return 0
        case .right: return .pi / 2
        case .back: return .pi
        case .left: return -.pi / 2
        }
    }
}

/// 一塊方形牆體。門窗、招牌、屋頂都相對它擺放，就不會浮在半空或插出牆外。
struct IsleBlock {
    var w: Float, h: Float, d: Float
    var x: Float, y: Float, z: Float

    var top: Float { y + h }
    func width(_ side: IsleSide) -> Float { side == .front || side == .back ? w : d }
    func reach(_ side: IsleSide) -> Float { side == .front || side == .back ? d / 2 : w / 2 }
}

enum IsleWindowStyle { case cross, plain, tall, arch, round, shoji, shutters }

extension IsleSculptor {
    // MARK: - 牆體

    @discardableResult
    func block(_ w: Float, _ h: Float, _ d: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, bevel: Float = 0.010) -> IsleBlock {
        box(w, h, d, x, y, z, paint, bevel: bevel)
        return IsleBlock(w: w, h: h, d: d, x: x, y: y, z: z)
    }

    /// 在牆面上雕刻：原點是牆腳正中央，+z 朝外，x 沿著牆往右。
    func face(_ b: IsleBlock, _ side: IsleSide = .front, _ body: () -> Void) {
        at(b.x, b.y, b.z, yaw: side.yaw) { at(0, 0, b.reach(side), body) }
    }

    /// 鋪滿佔地的基座，讓多格建築看起來是一個整體。
    func pad(_ footprint: IsleFootprint, _ paint: IslePaint, h: Float = 0.035) {
        switch footprint {
        case .corner:
            box(1.92, h, 0.92, 0, 0, -0.5, paint)
            box(0.92, h, 0.98, -0.5, 0, 0.47, paint)
        default:
            box(footprint.center.x * 2 + 0.92, h, footprint.center.z * 2 + 0.92, 0, 0, 0, paint)
        }
    }

    // MARK: - 門窗（都在牆面座標裡）

    /// 正圓薄片，朝 +z。
    func disc(_ r: Float, _ thick: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, seg: Int = 16) {
        at(x, y, z, pitch: .pi / 2) { cyl(r, thick, 0, 0, 0, paint, seg: seg) }
    }

    func window(_ c: IslePalette, _ x: Float, _ y: Float, _ w: Float, _ h: Float, _ style: IsleWindowStyle = .cross, frame: IslePaint? = nil) {
        let f = frame ?? c.white
        switch style {
        case .round:
            disc(w / 2 + 0.016, 0.014, x, y + h / 2, -0.004, f, seg: 14)
            disc(w / 2, 0.018, x, y + h / 2, -0.004, c.window, seg: 14)
            box(0.008, w * 0.96, 0.008, x, y + h / 2 - w * 0.48, 0.014, f, bevel: 0)
            return
        case .arch:
            disc(w / 2 + 0.016, 0.014, x, y + h - w / 2, -0.004, f, seg: 14)
            disc(w / 2, 0.018, x, y + h - w / 2, -0.004, c.window, seg: 14)
            box(w + 0.032, h - w / 2, 0.020, x, y, 0, f, bevel: 0)
            box(w, h - w / 2, 0.028, x, y, 0, c.window, bevel: 0)
            box(0.008, h * 0.96, 0.012, x, y, 0.012, f, bevel: 0)
            box(w + 0.05, 0.014, 0.05, x, y - 0.012, 0, f, bevel: 0)
            return
        case .shoji:
            box(w + 0.024, h + 0.024, 0.020, x, y - 0.012, 0, f, bevel: 0)
            box(w, h, 0.028, x, y, 0, c.paper, bevel: 0)
            let columns = max(1, Int((w / 0.06).rounded()))
            for i in 1..<max(2, columns) { box(0.006, h, 0.034, x - w / 2 + w * Float(i) / Float(columns), y, 0, f, bevel: 0) }
            box(w, 0.006, 0.033, x, y + h * 0.36, 0, f, bevel: 0)
            box(w, 0.006, 0.033, x, y + h * 0.70, 0, f, bevel: 0)
            return
        default:
            break
        }
        box(w + 0.030, h + 0.030, 0.022, x, y - 0.015, 0, f, bevel: 0)
        box(w, h, 0.030, x, y, 0, c.window, bevel: 0)
        if style != .plain { box(0.009, h, 0.038, x, y, 0, f, bevel: 0) }
        if style == .cross || style == .shutters { box(w, 0.009, 0.036, x, y + h * 0.5, 0, f, bevel: 0) }
        if style == .tall {
            box(w, 0.008, 0.036, x, y + h * 0.33, 0, f, bevel: 0)
            box(w, 0.008, 0.036, x, y + h * 0.66, 0, f, bevel: 0)
        }
        if style == .shutters {
            for side in [Float(-1), 1] { box(w * 0.46, h + 0.02, 0.026, x + side * (w * 0.73 + 0.018), y - 0.01, 0, c.second, bevel: 0) }
        }
        box(w + 0.05, 0.014, 0.056, x, y - 0.029, 0, f, bevel: 0)
    }

    /// 在一面或多面牆上平均排窗。`skip` 是正面底層要留給門的位置。
    func windows(
        _ b: IsleBlock, _ c: IslePalette, cols: Int, rows: Int = 1, w: Float = 0.09, h: Float = 0.11, base: Float = 0.10, step: Float = 0.24,
        _ style: IsleWindowStyle = .cross, sides: [IsleSide] = IsleSide.allCases, skip: Set<Int> = [], frame: IslePaint? = nil
    ) {
        for side in sides {
            let wide = side == .front || side == .back
            // 窄牆自動少排幾扇，窗距維持差不多
            let count = wide ? cols : max(1, Int((Float(cols) * b.width(side) / b.w).rounded()))
            face(b, side) {
                for row in 0..<rows {
                    for i in 0..<count where !(side == .front && row == 0 && skip.contains(i)) {
                        let x = b.width(side) * ((Float(i) + 0.5) / Float(count) - 0.5)
                        window(c, x, base + Float(row) * step, w, h, style, frame: frame)
                    }
                }
            }
        }
    }

    func door(_ c: IslePalette, _ x: Float, _ w: Float, _ h: Float, _ paint: IslePaint, arch: Bool = false, step: Bool = true) {
        let trim = paint.shade(-0.35)
        if arch {
            disc(w / 2 + 0.018, 0.016, x, h, -0.004, trim, seg: 14)
            disc(w / 2, 0.021, x, h, -0.004, paint, seg: 14)
        }
        box(w + 0.036, h + (arch ? 0 : 0.018), 0.024, x, 0, 0, trim, bevel: 0)
        box(w, h, 0.034, x, 0, 0, paint, bevel: 0)
        box(0.006, h * 0.92, 0.038, x, 0, 0, trim, bevel: 0)
        ball(0.009, x + w * 0.3, h * 0.48, 0.022, c.gold, seg: 6)
        if step { box(w + 0.06, 0.020, 0.06, x, 0, 0.030, c.stone, bevel: 0.004) }
    }

    /// 拉門，日式與中式共用。
    func slidingDoor(_ c: IslePalette, _ x: Float, _ w: Float, _ h: Float, frame: IslePaint? = nil) {
        let f = frame ?? c.darkWood
        box(w + 0.03, h + 0.016, 0.022, x, 0, 0, f, bevel: 0)
        box(w, h, 0.030, x, 0.006, 0, c.paper, bevel: 0)
        box(w, h * 0.24, 0.033, x, 0.006, 0, f.shade(0.18), bevel: 0)
        for i in 0...4 { box(0.007, h, 0.037, x - w / 2 + w * Float(i) / 4, 0.006, 0, f, bevel: 0) }
        for t in [Float(0.45), 0.68] { box(w, 0.006, 0.036, x, h * t, 0, f, bevel: 0) }
    }

    /// 條紋遮雨棚，往外斜下。
    func awning(_ x: Float, _ y: Float, _ w: Float, _ out: Float, _ a: IslePaint, _ b: IslePaint, drop: Float = 0.06) {
        let count = max(3, Int((w / 0.055).rounded()) | 1)
        let strip = w / Float(count)
        for i in 0..<count {
            let paint = i % 2 == 0 ? a : b
            let x0 = x - w / 2 + Float(i) * strip
            prism([(0, y), (0, y - 0.014), (out, y - drop - 0.014), (out, y - drop)], from: x0, to: x0 + strip, paint)
            box(strip, 0.026, 0.006, x0 + strip / 2, y - drop - 0.036, out - 0.004, paint.shade(-0.08), bevel: 0)
        }
    }

    /// 暖簾：一片一片的布。
    func noren(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ paint: IslePaint, pieces: Int = 4, out: Float = 0.03) {
        box(w + 0.03, 0.010, 0.010, x, y, out, IslePaint(0.36, 0.24, 0.17), bevel: 0)
        let each = w / Float(pieces)
        for i in 0..<pieces {
            box(each - 0.008, h, 0.006, x - w / 2 + each * (Float(i) + 0.5), y - h, out, paint.shade(i % 2 == 0 ? 0 : 0.05), bevel: 0)
        }
    }

    /// 看板：外框加發亮的板面與兩三筆「字」。
    func sign(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ board: IslePaint, _ ink: IslePaint, out: Float = 0.012, strokes: Int = 4) {
        box(w, h, 0.028, x, y, out, board, bevel: 0.003)
        let upright = h > w
        let size = upright ? min(w * 0.62, h / Float(strokes) * 0.66) : min(h * 0.58, w / Float(strokes) * 0.66)
        for i in 0..<strokes {
            let t = (Float(i) + 0.5) / Float(strokes) - 0.5
            at(upright ? x : x + t * w * 0.90, y + h / 2 - (upright ? t * h * 0.90 : 0) - size / 2, out + 0.015) { glyph(i + strokes, size, ink) }
        }
    }

    /// 像字又不是字的筆畫；幾種排法輪流用，看板才不會像蓋章。
    private func glyph(_ kind: Int, _ k: Float, _ ink: IslePaint) {
        let t = k * 0.15, thick: Float = 0.006
        func across(_ y: Float, _ w: Float, _ x: Float = 0) { box(k * w, t, thick, x * k, y * k, 0, ink, bevel: 0) }
        func down(_ x: Float, _ y: Float, _ h: Float) { box(t, k * h, thick, x * k, y * k, 0, ink, bevel: 0) }
        switch kind % 4 {
        case 0: across(0.84, 0.9); across(0.44, 0.7); across(0, 1); down(0, 0.1, 0.8)
        case 1: across(0.84, 0.86); across(0, 0.86); down(-0.36, 0.1, 0.8); down(0.36, 0.1, 0.8); across(0.42, 0.6)
        case 2: down(-0.3, 0, 1); across(0.66, 0.56, 0.18); across(0.3, 0.56, 0.18); down(0.2, 0, 0.8)
        default: across(0.72, 1); down(0, 0.1, 0.9); down(-0.32, 0, 0.44); down(0.32, 0, 0.44)
        }
    }

    func balcony(_ c: IslePalette, _ x: Float, _ y: Float, _ w: Float, _ out: Float, _ rail: IslePaint, floor: IslePaint? = nil) {
        box(w, 0.018, out, x, y, out / 2, floor ?? c.stone, bevel: 0.003)
        box(w, 0.010, 0.010, x, y + 0.085, out - 0.007, rail, bevel: 0)
        for side in [Float(-1), 1] { box(0.010, 0.010, out - 0.014, x + side * (w / 2 - 0.006), y + 0.084, out / 2 - 0.004, rail, bevel: 0) }
        let posts = max(3, Int((w / 0.05).rounded()))
        for i in 0...posts { box(0.007, 0.070, 0.007, x - w / 2 + 0.006 + (w - 0.012) * Float(i) / Float(posts), y + 0.016, out - 0.007, rail, bevel: 0) }
    }

    // MARK: - 擠出與旋轉曲面

    /// 凸多邊形斷面沿 x 擠出；斷面座標是 (z, y)，從側面看順時針或逆時針皆可。
    func prism(_ profile: [(z: Float, y: Float)], from x0: Float, to x1: Float, _ paint: IslePaint) {
        var area: Float = 0
        for i in profile.indices {
            let p = profile[i], q = profile[(i + 1) % profile.count]
            area += p.z * q.y - q.z * p.y
        }
        let ring = area > 0 ? profile.reversed() : profile
        let near = ring.map { V3(x1, $0.y, $0.z) }, far = ring.map { V3(x0, $0.y, $0.z) }
        polygon(near, paint)
        polygon(far.reversed(), paint)
        for i in ring.indices {
            let j = (i + 1) % ring.count
            polygon([near[j], near[i], far[i], far[j]], paint)
        }
    }

    /// 任意平面輪廓往上擠出（輪廓需為凸）；`inset` 是頂面縮小的比例。
    func plate(_ outline: [(x: Float, z: Float)], _ y: Float, _ h: Float, _ paint: IslePaint, side: IslePaint? = nil, taper: Float = 1) {
        var area: Float = 0
        for i in outline.indices {
            let p = outline[i], q = outline[(i + 1) % outline.count]
            area += p.x * q.z - q.x * p.z
        }
        let ring = area > 0 ? outline.reversed() : outline
        let cx = ring.reduce(0) { $0 + $1.x } / Float(ring.count), cz = ring.reduce(0) { $0 + $1.z } / Float(ring.count)
        let low = ring.map { V3(cx + ($0.x - cx) * taper, y, cz + ($0.z - cz) * taper) }
        let high = ring.map { V3($0.x, y + h, $0.z) }
        polygon(high, paint)
        polygon(low.reversed(), side ?? paint)
        for i in ring.indices {
            let j = (i + 1) % ring.count
            polygon([low[i], low[j], high[j], high[i]], side ?? paint)
        }
    }

    /// 旋轉曲面：洋蔥頂、火箭、花瓶、鐘。輪廓由下往上。
    func lathe(_ profile: [(r: Float, y: Float)], _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, seg: Int = 16, bands: [IslePaint] = []) {
        guard profile.count > 1 else { return }
        var normals: [(r: Float, y: Float)] = []
        for i in profile.indices {
            let a = profile[max(0, i - 1)], b = profile[min(profile.count - 1, i + 1)]
            normals.append((b.y - a.y, a.r - b.r))
        }
        let base = V3(x, y, z)
        func vertex(_ i: Int, _ k: Int) -> (V3, V3) {
            let a = Float(i % seg) / Float(seg) * 2 * .pi
            let p = profile[k], n = normals[k]
            return (base + V3(cos(a) * p.r, p.y, sin(a) * p.r), isleUnit(V3(cos(a) * n.r, n.y, sin(a) * n.r)))
        }
        for k in 0..<(profile.count - 1) {
            for i in 0..<seg {
                let tint = bands.isEmpty ? paint : bands[i * bands.count / seg]
                let (p00, n00) = vertex(i, k), (p10, n10) = vertex(i + 1, k)
                let (p01, n01) = vertex(i, k + 1), (p11, n11) = vertex(i + 1, k + 1)
                if profile[k].r > 0.0005 { emit(IsleTriangle(a: p10, b: p00, c: p01, na: n10, nb: n00, nc: n01, paint: tint)) }
                if profile[k + 1].r > 0.0005 { emit(IsleTriangle(a: p10, b: p01, c: p11, na: n10, nb: n01, nc: n11, paint: tint)) }
            }
        }
        if let first = profile.first, first.r > 0.0005 { polygon((0..<seg).map { vertex($0, 0).0 }, paint) }
        if let last = profile.last, last.r > 0.0005 { polygon((0..<seg).reversed().map { vertex($0, profile.count - 1).0 }, paint) }
    }

    /// 洋蔥頂。
    func onion(_ r: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, tip: IslePaint, seg: Int = 18) {
        lathe([(r * 0.78, 0), (r * 0.98, r * 0.28), (r, r * 0.55), (r * 0.86, r * 0.95), (r * 0.52, r * 1.35), (r * 0.20, r * 1.68), (r * 0.05, r * 2.0)], x, y, z, paint, seg: seg)
        cyl(r * 0.05, r * 0.3, x, y + r * 1.94, z, tip, seg: 6)
        ball(r * 0.11, x, y + r * 2.3, z, tip, seg: 8)
    }

    // MARK: - 屋頂

    /// 人字屋頂：牆色山牆加上有厚度、往外挑的兩片屋面。`alongZ` 時山牆朝正面。
    func gableRoof(_ b: IsleBlock, _ rise: Float, _ paint: IslePaint, wall: IslePaint, over: Float = 0.05, alongZ: Bool = false, ribs: Int = 0) {
        let span = (alongZ ? b.w : b.d) / 2, half = (alongZ ? b.d : b.w) / 2
        at(b.x, b.top, b.z, yaw: alongZ ? .pi / 2 : 0) {
            prism([(-span, 0), (span, 0), (0, rise)], from: -half, to: half, wall)
            let slope = rise / span, t: Float = 0.034, out = span + over, end = half + over
            for side in [Float(1), -1] {
                prism([(0, rise), (side * out, -over * slope), (side * out, -over * slope + t), (0, rise + t)], from: -end, to: end, paint)
                for i in 0..<ribs {
                    let x = -end + end * 2 * (Float(i) + 0.5) / Float(ribs)
                    let low = -over * slope + t
                    prism([(side * 0.01, rise + t - 0.01), (side * out, low - 0.01), (side * out, low + 0.008), (side * 0.01, rise + t + 0.008)], from: x - 0.007, to: x + 0.007, paint.shade(0.14))
                }
            }
            box(end * 2 + 0.012, 0.026, 0.044, 0, rise + t - 0.014, 0, paint.shade(-0.18), bevel: 0.006)
        }
    }

    func hipRoof(_ b: IsleBlock, _ rise: Float, _ paint: IslePaint, over: Float = 0.05, top: Float = 0) {
        let w = b.w + over * 2, d = b.d + over * 2
        box(w, 0.026, d, b.x, b.top, b.z, paint.shade(-0.16), bevel: 0.004)
        // 長邊留屋脊
        let ridgeW = max(top, max(0, w - d) / w), ridgeD = max(top, max(0, d - w) / d)
        hip(w - 0.012, rise, d - 0.012, b.x, b.top + 0.026, b.z, paint, topW: max(0.02, ridgeW), topD: max(0.02, ridgeD))
    }

    /// 平屋頂加女兒牆。
    func parapet(_ b: IsleBlock, _ paint: IslePaint, floor: IslePaint, h: Float = 0.05, over: Float = 0.014) {
        let w = b.w + over * 2, d = b.d + over * 2, t: Float = 0.032
        box(w - 0.02, 0.014, d - 0.02, b.x, b.top, b.z, floor, bevel: 0)
        for side in [Float(1), -1] {
            box(w, h, t, b.x, b.top - 0.004, b.z + side * (d - t) / 2, paint, bevel: 0.004)
            box(t, h - 0.003, d - t * 2, b.x + side * (w - t) / 2, b.top - 0.004, b.z, paint, bevel: 0)
        }
    }

    /// 東方曲面屋頂：屋面微凹、四角起翹。`ridge` 是屋脊長度比例。
    func curvedRoof(
        _ w: Float, _ d: Float, _ rise: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint,
        lift: Float = 0.05, ridge: Float = 0.5, trim: IslePaint? = nil, ornament: Bool = true
    ) {
        let alongX = w >= d
        let long = alongX ? w : d, short = alongX ? d : w
        let steps = 5, split = 6, edge = trim ?? paint.shade(-0.25)
        func point(_ u: Float, _ side: Int, _ k: Int) -> V3 {
            // u：-1...1 沿著該邊；k：由簷往脊
            let t = Float(k) / Float(steps)
            let halfL = long / 2 * (1 - t) + long / 2 * ridge * t, halfS = short / 2 * (1 - t) + 0.012 * t
            let a = abs(u), up: Float = lift * a * a * a * (1 - t) * (1 - t)
            let h: Float = rise * (0.45 * t + 0.55 * t * t) + up
            switch side {
            case 0: return V3(u * halfL, h, halfS)
            case 1: return V3(halfL, h, -u * halfS)
            case 2: return V3(-u * halfL, h, -halfS)
            default: return V3(-halfL, h, u * halfS)
            }
        }
        at(x, y, z, yaw: alongX ? 0 : .pi / 2) {
            let drop = V3(0, -0.022, 0)
            for side in 0..<4 {
                for i in 0..<split {
                    let u0 = Float(i) / Float(split) * 2 - 1, u1 = Float(i + 1) / Float(split) * 2 - 1
                    for k in 0..<steps {
                        let a = point(u0, side, k), b = point(u1, side, k), c = point(u1, side, k + 1), e = point(u0, side, k + 1)
                        let tone = paint.shade(k % 2 == 0 ? 0 : 0.05)
                        polygon([a, b, c], tone)
                        polygon([a, c, e], tone)
                    }
                    let a = point(u0, side, 0), b = point(u1, side, 0)
                    polygon([a + drop, b + drop, b, a], edge)
                    polygon([b + drop, a + drop, V3(0, -0.022, 0)], edge)
                }
            }
            let ridgeLength = max(0.05, long * ridge)
            box(ridgeLength + 0.03, 0.034, 0.036, 0, rise - 0.008, 0, edge, bevel: 0.006)
            if ornament, ridge > 0.05 {
                for side in [Float(1), -1] { box(0.026, 0.046, 0.040, side * (ridgeLength / 2 + 0.008), rise + 0.004, 0, edge.shade(0.18), bevel: 0.006) }
            }
        }
    }

    // MARK: - 植栽與街道小物

    func bush(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ r: Float, flower: IslePaint? = nil) {
        ball(r, x, y + r * 0.55, z, c.leaf, seg: 8)
        ball(r * 0.7, x + r * 0.6, y + r * 0.42, z + r * 0.25, c.darkLeaf, seg: 7)
        guard let flower else { return }
        for (dx, dy, dz) in [(Float(0.1), Float(1.35), Float(0.5)), (-0.5, 1.0, 0.65), (0.6, 0.85, 0.75)] {
            ball(r * 0.2, x + dx * r, y + dy * r, z + dz * r, flower, seg: 5)
        }
    }

    func tree(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float, _ crown: IslePaint? = nil) {
        let leaf = crown ?? c.leaf
        cone(0.040 * k, 0.026 * k, 0.28 * k, x, y, z, c.wood, seg: 7)
        ball(0.16 * k, x, y + 0.40 * k, z, leaf, sy: 0.9, seg: 11)
        ball(0.11 * k, x + 0.10 * k, y + 0.35 * k, z + 0.05 * k, leaf.shade(-0.09), seg: 9)
        ball(0.11 * k, x - 0.09 * k, y + 0.37 * k, z + 0.06 * k, leaf.shade(0.09), seg: 9)
        ball(0.10 * k, x + 0.02 * k, y + 0.51 * k, z + 0.01 * k, leaf.shade(0.20), seg: 9)
    }

    func cypress(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float) {
        cyl(0.014 * k, 0.07 * k, x, y, z, c.wood, seg: 6)
        lathe([(0.02 * k, 0.05 * k), (0.062 * k, 0.13 * k), (0.058 * k, 0.26 * k), (0.030 * k, 0.42 * k), (0, 0.52 * k)], x, y, z, IslePaint(0.22, 0.45, 0.33), seg: 9)
    }

    func bamboo(_ x: Float, _ y: Float, _ z: Float, _ h: Float, lean: Float = 0) {
        let stalk = IslePaint(0.55, 0.72, 0.36), leaf = IslePaint(0.42, 0.68, 0.36)
        at(x, y, z, roll: lean) {
            cyl(0.016, h, 0, 0, 0, stalk, seg: 6)
            for i in 1..<5 { cyl(0.019, 0.008, 0, h * Float(i) / 5, 0, stalk.shade(-0.18), seg: 6) }
            for i in 0..<6 {
                let a = Float(i) * 2.1, t: Float = 0.56 + Float(i) * 0.08, r: Float = 0.105 - Float(i) * 0.006
                at(0, h * t, 0, yaw: a, roll: -0.30) { ball(r, r * 0.62, 0, 0, leaf.shade(Float(i % 3) * 0.09 - 0.08), sy: 0.34, sz: 0.62, seg: 8) }
            }
            ball(0.075, 0, h, 0, leaf.shade(0.14), sy: 1.1, seg: 8)
        }
    }

    func pot(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float = 1, _ flower: IslePaint? = nil) {
        cone(0.022 * k, 0.032 * k, 0.045 * k, x, y, z, IslePaint(0.78, 0.45, 0.32), seg: 8)
        ball(0.036 * k, x, y + 0.065 * k, z, c.leaf, seg: 7)
        if let flower {
            ball(0.014 * k, x + 0.014 * k, y + 0.095 * k, z + 0.016 * k, flower, seg: 5)
            ball(0.012 * k, x - 0.018 * k, y + 0.085 * k, z + 0.020 * k, flower.shade(0.2), seg: 5)
        }
    }

    func lamp(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, h: Float = 0.24) {
        cyl(0.018, 0.014, x, y, z, c.iron, seg: 8)
        cyl(0.008, h, x, y, z, c.iron, seg: 6)
        ball(0.025, x, y + h + 0.014, z, c.bulb, seg: 8)
        cone(0.030, 0.004, 0.018, x, y + h + 0.030, z, c.iron, seg: 8)
    }

    /// 紙燈籠，`y` 是燈籠中心；上面的繩子要自己接。
    func chochin(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ r: Float = 0.032, _ paint: IslePaint? = nil) {
        ball(r, x, y, z, paint ?? c.lantern, sy: 1.25, seg: 9)
        cyl(r * 0.55, r * 0.3, x, y + r * 1.08, z, c.ink, seg: 7)
        cyl(r * 0.55, r * 0.3, x, y - r * 1.38, z, c.ink, seg: 7)
    }

    /// 兩點之間垂下來的燈串。
    func bulbs(_ from: V3, _ to: V3, _ count: Int, _ paints: [IslePaint], sag: Float = 0.06, line: IslePaint = IslePaint(0.25, 0.25, 0.30)) {
        var last = from
        for i in 1...(count + 1) {
            let t = Float(i) / Float(count + 1)
            let p = from + (to - from) * t - V3(0, sag * 4 * t * (1 - t), 0)
            rod(last, p, 0.004, line, seg: 4)
            if i <= count { ball(0.014, p.x, p.y - 0.010, p.z, paints[i % paints.count], seg: 6) }
            last = p
        }
    }

    func flag(_ x: Float, _ y: Float, _ z: Float, _ pole: IslePaint, _ cloth: IslePaint, h: Float = 0.14) {
        cyl(0.007, h, x, y, z, pole, seg: 6)
        box(0.09, 0.050, 0.008, x + 0.050, y + h - 0.056, z, cloth, bevel: 0)
    }

    /// 立式長旗（のぼり）。
    func banner(_ x: Float, _ y: Float, _ z: Float, _ cloth: IslePaint, _ ink: IslePaint, h: Float = 0.30) {
        cyl(0.006, h, x, y, z, IslePaint(0.30, 0.30, 0.34), seg: 5)
        box(0.066, h * 0.68, 0.006, x + 0.038, y + h * 0.28, z, cloth, bevel: 0)
        for i in 0..<3 { box(0.028, h * 0.07, 0.012, x + 0.040, y + h * (0.38 + Float(i) * 0.18), z, ink, bevel: 0) }
    }

    func bench(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, yaw: Float = 0, w: Float = 0.16, _ paint: IslePaint? = nil) {
        at(x, y, z, yaw: yaw) {
            for side in [Float(-1), 1] { box(0.014, 0.046, 0.05, side * (w / 2 - 0.022), 0, 0, c.iron, bevel: 0) }
            box(w, 0.012, 0.062, 0, 0.046, 0, paint ?? c.wood, bevel: 0.003)
            box(w, 0.040, 0.010, 0, 0.066, -0.030, paint ?? c.wood, bevel: 0.002)
            for side in [Float(-1), 1] { box(0.012, 0.05, 0.008, side * (w / 2 - 0.022), 0.054, -0.030, c.iron, bevel: 0) }
        }
    }

    func table(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ top: IslePaint, r: Float = 0.048, parasol: (IslePaint, IslePaint)? = nil) {
        cyl(0.008, 0.07, x, y, z, c.iron, seg: 6)
        cyl(r, 0.010, x, y + 0.070, z, top, seg: 12)
        for side in [Float(-1), 1] {
            cyl(0.020, 0.008, x + side * (r + 0.030), y + 0.042, z, c.wood, seg: 8)
            cyl(0.006, 0.042, x + side * (r + 0.030), y, z, c.iron, seg: 5)
        }
        guard let parasol else { return }
        cyl(0.006, 0.17, x, y + 0.08, z, c.white, seg: 5)
        self.parasol(x, y + 0.20, z, r * 2.3, 0.05, parasol.0, parasol.1)
    }

    /// 傘面：一瓣一瓣交錯配色。
    func parasol(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ h: Float, _ a: IslePaint, _ b: IslePaint, seg: Int = 8) {
        let top = V3(x, y + h, z), low = V3(x, y + h * 0.16, z)
        for i in 0..<seg {
            let a0 = Float(i) / Float(seg) * 2 * .pi, a1 = Float(i + 1) / Float(seg) * 2 * .pi
            let p0 = V3(x + cos(a0) * r, y, z + sin(a0) * r), p1 = V3(x + cos(a1) * r, y, z + sin(a1) * r)
            let paint = i % 2 == 0 ? a : b
            polygon([p1, p0, top], paint)
            polygon([p0, p1, low], paint.shade(-0.25))
        }
        ball(0.008, x, y + h, z, a, seg: 5)
    }

    func barrel(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ k: Float = 1) {
        lathe([(0.034 * k, 0), (0.042 * k, 0.040 * k), (0.034 * k, 0.085 * k)], x, y, z, c.wood, seg: 10)
        cyl(0.040 * k, 0.008 * k, x, y + 0.020 * k, z, c.iron, seg: 10)
        cyl(0.040 * k, 0.008 * k, x, y + 0.058 * k, z, c.iron, seg: 10)
    }

    /// 木箱，可裝水果蔬菜。
    func crate(_ c: IslePalette, _ x: Float, _ y: Float, _ z: Float, _ goods: IslePaint? = nil, yaw: Float = 0) {
        at(x, y, z, yaw: yaw) {
            box(0.085, 0.045, 0.062, 0, 0, 0, c.wood.shade(0.15), bevel: 0.004)
            guard let goods else { return }
            for i in 0..<6 { ball(0.016, (Float(i % 3) - 1) * 0.025, 0.046, (Float(i / 3) - 0.5) * 0.028, goods.shade(Float(i % 3) * 0.08 - 0.06), seg: 6) }
        }
    }

    /// 欄杆或矮籬：兩點之間等距立柱。
    func fence(_ from: V3, _ to: V3, _ posts: Int, _ paint: IslePaint, h: Float = 0.08, rails: Int = 2) {
        for i in 0...posts {
            let p = from + (to - from) * (Float(i) / Float(posts))
            box(0.014, h, 0.014, p.x, p.y, p.z, paint, bevel: 0)
        }
        for i in 0..<rails {
            let up = V3(0, h * (rails == 1 ? 0.82 : 0.42 + 0.42 * Float(i)), 0)
            rod(from + up, to + up, 0.005, paint.shade(-0.06), seg: 4)
        }
    }

    /// 往 +z 方向下降的台階。
    func steps(_ x: Float, _ z: Float, _ w: Float, _ height: Float, _ count: Int, _ paint: IslePaint, run: Float = 0.045, y: Float = 0) {
        for i in 0..<count {
            let h = height * Float(count - i) / Float(count + 1)
            box(w, h, run, x, y, z + run * (Float(i) + 0.5), paint.shade(i % 2 == 0 ? 0 : 0.05), bevel: 0.003)
        }
    }

    func chimney(_ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, h: Float = 0.14, smoking: Bool = true) {
        box(0.065, h, 0.065, x, y, z, paint, bevel: 0.006)
        box(0.082, 0.020, 0.082, x, y + h, z, paint.shade(-0.2), bevel: 0.004)
        if smoking { smoke(x, y + h + 0.03, z) }
    }

    /// 直立輪子，面向 ±x。
    func wheel(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ paint: IslePaint, hub: IslePaint, thick: Float = 0.02) {
        at(x - thick / 2, y, z, roll: -.pi / 2) {
            cyl(r, thick, 0, 0, 0, paint, seg: 14)
            cyl(r * 0.45, thick + 0.008, 0, -0.004, 0, hub, seg: 10)
        }
    }

    /// 石砌水池：石緣、水面。
    func pond(_ w: Float, _ d: Float, _ x: Float, _ y: Float, _ z: Float, rim: IslePaint, water: IslePaint, h: Float = 0.03) {
        box(w, h, d, x, y, z, rim, bevel: 0.006)
        box(w - 0.05, 0.006, d - 0.05, x, y + h, z, water, bevel: 0)
    }

    func roundPond(_ r: Float, _ x: Float, _ y: Float, _ z: Float, rim: IslePaint, water: IslePaint, h: Float = 0.03) {
        cyl(r, h, x, y, z, rim, seg: 20)
        cyl(r - 0.03, 0.006, x, y + h, z, water, seg: 20)
    }

    /// 船身：尖頭朝 +x；`stern` 是船尾寬度比例。
    func hull(_ length: Float, _ width: Float, _ h: Float, _ paint: IslePaint, deck: IslePaint, stern: Float = 0.6, taper: Float = 0.72, stripe: IslePaint? = nil) {
        let l = length / 2, w = width / 2
        let shape: [(x: Float, z: Float)] = [(l, 0), (l * 0.62, w * 0.72), (l * 0.1, w), (-l * 0.7, w * 0.94), (-l, w * stern), (-l, -w * stern), (-l * 0.7, -w * 0.94), (l * 0.1, -w), (l * 0.62, -w * 0.72)]
        plate(shape, 0, h, paint, taper: taper)
        plate(shape.map { ($0.x * 0.88, $0.z * 0.84) }, h, 0.006, deck)
        guard let stripe else { return }
        // 水線：跟著船身在該高度的斷面走，只凸出一點點
        let low = taper + (1 - taper) * 0.34, high = taper + (1 - taper) * 0.52, out: Float = 1.012
        plate(shape.map { ($0.x * high * out, $0.z * high * out) }, h * 0.34, h * 0.18, stripe, taper: low / high)
    }

    /// 拱圈：半圓環加兩根柱腳，面向 +z。`span` 是開口寬。
    func archway(_ span: Float, _ legs: Float, _ thick: Float, _ depth: Float, _ paint: IslePaint, seg: Int = 9) {
        let inner = span / 2, outer = inner + thick
        if legs > 0 {
            for side in [Float(-1), 1] { box(thick, legs, depth, side * (inner + thick / 2), 0, 0, paint, bevel: 0) }
        }
        for i in 0..<seg {
            let a0 = Float(i) / Float(seg) * .pi, a1 = Float(i + 1) / Float(seg) * .pi
            let p = [V3(cos(a0) * inner, sin(a0) * inner, 0), V3(cos(a0) * outer, sin(a0) * outer, 0), V3(cos(a1) * outer, sin(a1) * outer, 0), V3(cos(a1) * inner, sin(a1) * inner, 0)]
                .map { $0 + V3(0, legs, 0) }
            let near = V3(0, 0, depth / 2), tone = paint.shade(i % 2 == 0 ? 0.03 : -0.04)
            polygon(p.map { $0 + near }, tone)
            polygon(p.reversed().map { $0 - near }, tone)
            polygon([p[1] + near, p[1] - near, p[2] - near, p[2] + near], tone)
            polygon([p[3] + near, p[3] - near, p[0] - near, p[0] + near], tone)
        }
    }

    func star(_ r: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint, thick: Float = 0.016) {
        let front = V3(x, y, z + thick), back = V3(x, y, z - thick)
        for i in 0..<10 {
            func tip(_ k: Int) -> V3 {
                let a = Float(k) / 10 * 2 * .pi + .pi / 2, d = k % 2 == 0 ? r : r * 0.45
                return V3(x + cos(a) * d, y + sin(a) * d, z)
            }
            polygon([tip(i), tip(i + 1), front], paint)
            polygon([tip(i + 1), tip(i), back], paint)
        }
    }
}
