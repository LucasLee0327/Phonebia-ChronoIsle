import Foundation

/// 把藍圖畫成 2.5D 等角微縮圖的小型軟體繪圖器：有深度緩衝、平滑光影與夜間光暈。
/// 2.5D 海島、圖鑑縮圖、開箱卡與明信片共用，不需要 GPU 場景，也能在單元測試裡直接驗證像素。
public enum IsleMiniatureRenderer {
    /// 等角投影：一格地塊寬 66、高 33（與 2.5D 場景相同）。
    public static let tileHalfWidth: Float = 33
    public static let tileHalfHeight: Float = 16.5
    public static let heightScale: Float = 42

    public struct Frame: Hashable, Sendable {
        /// 模型原點左、右、上、下各保留的點數。多格建築的原點在基準格，左右不對稱。
        public var left: Float
        public var right: Float
        public var above: Float
        public var below: Float

        public static let building = Frame(halfWidth: 42, above: 92, below: 22)
        public var width: Float { left + right }
        public var height: Float { above + below }

        public init(left: Float, right: Float, above: Float, below: Float) {
            self.left = left
            self.right = right
            self.above = above
            self.below = below
        }

        public init(halfWidth: Float, above: Float, below: Float) {
            self.init(left: halfWidth, right: halfWidth, above: above, below: below)
        }

        /// 剛好裝得下這些格子的畫框；座標以基準格為原點。
        public static func covering(_ cells: [IsleTile]) -> Frame {
            var frame = building
            for cell in cells {
                let side = Float(cell.x - cell.y) * tileHalfWidth, down = Float(cell.x + cell.y) * tileHalfHeight
                frame.left = max(frame.left, building.left - side)
                frame.right = max(frame.right, building.right + side)
                frame.above = max(frame.above, building.above - down)
                frame.below = max(frame.below, building.below + down)
            }
            return frame
        }
    }

    public struct Bitmap: Sendable {
        public let width: Int
        public let height: Int
        /// 預乘 alpha 的 RGBA8。
        public let pixels: [UInt8]

        /// 所有影格共同的非透明範圍（像素）。
        static func contentBounds(of bitmaps: [Bitmap]) -> (x: Int, y: Int, width: Int, height: Int)? {
            guard let first = bitmaps.first else { return nil }
            var minX = first.width, minY = first.height, maxX = -1, maxY = -1
            for bitmap in bitmaps {
                for y in 0..<bitmap.height {
                    for x in 0..<bitmap.width where bitmap.pixels[(y * bitmap.width + x) * 4 + 3] > 0 {
                        minX = min(minX, x)
                        maxX = max(maxX, x)
                        minY = min(minY, y)
                        maxY = max(maxY, y)
                    }
                }
            }
            return maxX < minX ? nil : (minX, minY, maxX - minX + 1, maxY - minY + 1)
        }

        func cropped(to rect: (x: Int, y: Int, width: Int, height: Int)) -> Bitmap {
            var out: [UInt8] = []
            out.reserveCapacity(rect.width * rect.height * 4)
            for y in rect.y..<(rect.y + rect.height) {
                let start = (y * width + rect.x) * 4
                out.append(contentsOf: pixels[start..<(start + rect.width * 4)])
            }
            return Bitmap(width: rect.width, height: rect.height, pixels: out)
        }
    }

    struct Light {
        var sun: V3
        var sky: V3
        var ground: V3
        var bloom: Float

        static func resolve(_ time: ResolvedTimeOfDay) -> Light {
            switch time {
            case .dawn:
                return Light(sun: V3(0.62, 0.46, 0.38), sky: V3(0.60, 0.52, 0.60), ground: V3(0.40, 0.34, 0.40), bloom: 0.35)
            case .day:
                return Light(sun: V3(0.56, 0.54, 0.46), sky: V3(0.58, 0.62, 0.66), ground: V3(0.40, 0.42, 0.42), bloom: 0)
            case .dusk:
                return Light(sun: V3(0.64, 0.40, 0.24), sky: V3(0.50, 0.42, 0.54), ground: V3(0.32, 0.26, 0.36), bloom: 0.55)
            case .night:
                return Light(sun: V3(0.20, 0.27, 0.40), sky: V3(0.27, 0.34, 0.54), ground: V3(0.16, 0.20, 0.34), bloom: 0.85)
            }
        }
    }

    private static let viewDirection = isleUnit(V3(0.612, 0.5, 0.612))
    /// 陽光從左前方來：左牆亮、右牆暗，立體感最清楚。
    private static let sunDirection = isleUnit(V3(-0.16, 0.80, 0.58))
    private static let supersample = 2

    /// 從太陽看出去的深度圖，讓屋簷、陽台在自己的牆上留下影子。
    private struct ShadowMap {
        private let side: Int
        private let right = isleUnit(isleCross(V3(0, 1, 0), sunDirection))
        private let up: V3
        private var origin = V3.zero
        private var perUnit: Float = 1
        private var depth: [Float]

        init(_ triangles: [IsleTriangle], side: Int) {
            self.side = side
            up = isleCross(sunDirection, right)
            depth = [Float](repeating: -.greatestFiniteMagnitude, count: side * side)
            var low = V3(repeating: .greatestFiniteMagnitude), high = V3(repeating: -.greatestFiniteMagnitude)
            for t in triangles where t.paint.alpha > 0.999 {
                for p in [t.a, t.b, t.c] {
                    let q = flat(p)
                    low = V3(min(low.x, q.x), min(low.y, q.y), 0)
                    high = V3(max(high.x, q.x), max(high.y, q.y), 0)
                }
            }
            guard low.x < high.x, low.y < high.y else { return }
            origin = low
            perUnit = Float(side - 2) / max(high.x - low.x, high.y - low.y)
            for t in triangles where t.paint.alpha > 0.999 { stamp(t) }
        }

        private func flat(_ p: V3) -> V3 { V3(isleDot(p, right), isleDot(p, up), isleDot(p, sunDirection)) }

        private func place(_ p: V3) -> V3 {
            let q = flat(p)
            return V3((q.x - origin.x) * perUnit + 1, (q.y - origin.y) * perUnit + 1, q.z)
        }

        private mutating func stamp(_ t: IsleTriangle) {
            let a = place(t.a), b = place(t.b), c = place(t.c)
            let area: Float = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            guard abs(area) > 0.0001 else { return }
            let inv = 1 / area, last = side - 1
            let minX = max(0, Int(min(a.x, b.x, c.x))), maxX = min(last, Int(max(a.x, b.x, c.x)) + 1)
            let minY = max(0, Int(min(a.y, b.y, c.y))), maxY = min(last, Int(max(a.y, b.y, c.y)) + 1)
            guard minX <= maxX, minY <= maxY else { return }
            for y in minY...maxY {
                for x in minX...maxX {
                    let px = Float(x) + 0.5, py = Float(y) + 0.5
                    let wb: Float = ((px - a.x) * (c.y - a.y) - (py - a.y) * (c.x - a.x)) * inv
                    let wc: Float = ((b.x - a.x) * (py - a.y) - (b.y - a.y) * (px - a.x)) * inv
                    let wa: Float = 1 - wb - wc
                    guard wa >= 0, wb >= 0, wc >= 0 else { continue }
                    let z: Float = a.z * wa + b.z * wb + c.z * wc
                    let i = y * side + x
                    if z > depth[i] { depth[i] = z }
                }
            }
        }

        /// 0 = 全在影子裡，1 = 全照得到。
        func light(at p: V3, normal: V3) -> Float {
            let q = place(p + normal * 0.012)
            var lit: Float = 0
            for (dx, dy) in [(Float(-0.8), Float(-0.3)), (0.3, -0.8), (0.8, 0.3), (-0.3, 0.8)] {
                let x = min(side - 1, max(0, Int(q.x + dx))), y = min(side - 1, max(0, Int(q.y + dy)))
                if depth[y * side + x] <= q.z + 0.018 { lit += 0.25 }
            }
            return lit
        }
    }

    /// `footprint` 是建築佔的格子（基準格為原點），用來畫腳下的接觸陰影；空的就不畫。
    /// `frontEdge` 有值時只留下 z 大於它的部分（直角形建築的前段）。
    public static func render(
        _ triangles: [IsleTriangle],
        time: ResolvedTimeOfDay,
        frame: Frame = .building,
        scale: Float = 3,
        footprint: [IsleTile] = [IsleTile(0, 0)],
        frontEdge: Float? = nil,
        shadowDetail: Int = 288
    ) -> Bitmap {
        let ss = Float(supersample)
        let unit = scale * ss
        let outW = Int((frame.width * scale).rounded()), outH = Int((frame.height * scale).rounded())
        let w = outW * supersample, h = outH * supersample
        let count = w * h
        var color = [SIMD4<Float>](repeating: .zero, count: count)
        var glow = [V3](repeating: .zero, count: count)
        var depth = [Float](repeating: -.greatestFiniteMagnitude, count: count)
        // 不透明的面先只記「看到哪一片、哪個位置」，最後每個像素只算一次光
        var seen = [Int32](repeating: -1, count: count)
        var weights = [SIMD2<Float>](repeating: .zero, count: count)
        let light = Light.resolve(time)
        let shadow = ShadowMap(triangles, side: shadowDetail)

        func project(_ p: V3) -> V3 {
            V3(
                (frame.left + (p.x - p.z) * tileHalfWidth) * unit,
                (frame.above - p.y * heightScale + (p.x + p.z) * tileHalfHeight) * unit,
                isleDot(p, viewDirection)
            )
        }

        func shade(_ paint: IslePaint, _ n: V3, sun: Float, open: Float) -> V3 {
            let base = V3(paint.r, paint.g, paint.b)
            let hemi = (light.ground + (light.sky - light.ground) * (n.y * 0.5 + 0.5)) * open
            let diffuse = max(0, isleDot(n, sunDirection)) * sun
            var out = base * (hemi + light.sun * diffuse)
            if paint.finish != .matte {
                let half = isleUnit(sunDirection + viewDirection)
                let sharp: Float = paint.finish == .metal ? 18 : 36
                let spec = pow(max(0, isleDot(n, half)), sharp) * (paint.finish == .metal ? 0.55 : 0.32) * sun
                out += (paint.finish == .metal ? base : V3(repeating: 1)) * light.sun * (spec * 1.6)
            }
            return out + (base - out) * paint.glow
        }

        func raster(_ t: IsleTriangle, strict: Bool = false, _ body: (Int, Float, Float, Float, Float) -> Void) {
            let a = project(t.a), b = project(t.b), c = project(t.c)
            let area: Float = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            // 螢幕 y 朝下：正面（逆時針）面積為負
            guard area < -0.0001 else { return }
            let minX = max(0, Int(min(a.x, b.x, c.x))), maxX = min(w - 1, Int(max(a.x, b.x, c.x)) + 1)
            let minY = max(0, Int(min(a.y, b.y, c.y))), maxY = min(h - 1, Int(max(a.y, b.y, c.y)) + 1)
            guard minX <= maxX, minY <= maxY else { return }
            let inv = 1 / area
            // 不透明的面稍微重疊才沒有縫；半透明的面重疊會疊出格線，所以取樣點錯開一點點、邊界不重複算
            let slack: Float = strict ? 0 : -0.0005, nudge: Float = strict ? 0.0137 : 0
            for y in minY...maxY {
                let py = Float(y) + 0.5 + nudge
                for x in minX...maxX {
                    let px = Float(x) + 0.5 + nudge * 0.6
                    let wb: Float = ((px - a.x) * (c.y - a.y) - (py - a.y) * (c.x - a.x)) * inv
                    let wc: Float = ((b.x - a.x) * (py - a.y) - (b.y - a.y) * (px - a.x)) * inv
                    let wa: Float = 1 - wb - wc
                    if wa < slack || wb < slack || wc < slack { continue }
                    let z: Float = a.z * wa + b.z * wb + c.z * wc
                    let i = y * w + x
                    if z > depth[i] { body(i, z, wa, wb, wc) }
                }
            }
        }

        if !footprint.isEmpty { drawContactShadow(into: &color, w, h, frame: frame, unit: unit, footprint: footprint) }

        var translucent: [(Float, IsleTriangle)] = []
        for (index, t) in triangles.enumerated() {
            if t.paint.alpha < 0.999 {
                translucent.append((isleDot(t.a + t.b + t.c, viewDirection), t))
            } else {
                raster(t) { i, z, _, wb, wc in
                    depth[i] = z
                    seen[i] = Int32(index)
                    weights[i] = SIMD2(wb, wc)
                }
            }
        }

        // 轉角與縫隙暗一點（成對取樣：平面上兩側剛好抵消，只有凹處會變暗）
        let near = max(1, Int(1.3 * unit)), far = max(2, Int(3.2 * unit))
        let pairs = [(near, 0), (0, near), (far, far / 2), (far, -far / 2), (0, far)]
        for y in 0..<h {
            for x in 0..<w {
                let i = y * w + x
                let index = Int(seen[i])
                guard index >= 0 else { continue }
                let t = triangles[index]
                let wb = weights[i].x, wc = weights[i].y, wa = 1 - wb - wc
                let n = t.na == t.nb && t.nb == t.nc ? t.na : isleUnit(t.na * wa + t.nb * wb + t.nc * wc)
                let p: V3 = t.a * wa + t.b * wb + t.c * wc
                var crease: Float = 0
                let mine = depth[i]
                for (dx, dy) in pairs {
                    let x0 = x - dx, x1 = x + dx, y0 = y - dy, y1 = y + dy
                    guard x0 >= 0, x1 < w, min(y0, y1) >= 0, max(y0, y1) < h else { continue }
                    let first = depth[y0 * w + x0], second = depth[y1 * w + x1]
                    guard first > -1000, second > -1000 else { continue }
                    let rise: Float = (first + second) * 0.5 - mine
                    // 前景細物（燈柱、欄杆）離得遠，不算凹角
                    if rise > 0.004 { crease += min(1, rise * 14) * max(0, 1 - rise / 0.16) }
                }
                let open: Float = 1 - min(0.42, crease * 0.15)
                let facing = isleDot(n, sunDirection) > 0
                color[i] = SIMD4(shade(t.paint, n, sun: facing ? shadow.light(at: p, normal: n) : 0, open: open), 1)
                glow[i] = V3(t.paint.r, t.paint.g, t.paint.b) * t.paint.glow
                if let frontEdge, p.z <= frontEdge { seen[i] = -1 }
            }
        }

        for (_, t) in translucent.sorted(by: { $0.0 < $1.0 }) {
            let flat = t.na == t.nb && t.nb == t.nc
            let ca = shade(t.paint, isleUnit(t.na), sun: 1, open: 1)
            let cb = flat ? ca : shade(t.paint, isleUnit(t.nb), sun: 1, open: 1)
            let cc = flat ? ca : shade(t.paint, isleUnit(t.nc), sun: 1, open: 1)
            let emitted = V3(t.paint.r, t.paint.g, t.paint.b) * t.paint.glow
            let alpha = t.paint.alpha
            raster(t, strict: true) { i, _, wa, wb, wc in
                let rgb: V3 = ca * wa + cb * wb + cc * wc
                let old = color[i]
                color[i] = SIMD4(rgb * alpha, alpha) + old * (1 - alpha)
                glow[i] = glow[i] * (1 - alpha * 0.5) + emitted * alpha
            }
        }

        if frontEdge != nil {
            for i in 0..<count where seen[i] < 0 {
                color[i] = .zero
                glow[i] = .zero
            }
        }

        // 縮回輸出解析度（抗鋸齒）
        var out = [SIMD4<Float>](repeating: .zero, count: outW * outH)
        var light4 = [V3](repeating: .zero, count: outW * outH)
        let weight = 1 / Float(supersample * supersample)
        for y in 0..<outH {
            for x in 0..<outW {
                var sum = SIMD4<Float>.zero
                var g = V3.zero
                for sy in 0..<supersample {
                    for sx in 0..<supersample {
                        let i = (y * supersample + sy) * w + x * supersample + sx
                        sum += color[i]
                        g += glow[i]
                    }
                }
                out[y * outW + x] = sum * weight
                light4[y * outW + x] = g * weight
            }
        }
        if light.bloom > 0 {
            let radius = max(1, Int(scale * 3.2))
            let halo = blurred(light4, outW, outH, radius)
            for i in 0..<out.count {
                let add = halo[i] * light.bloom
                let peak = max(add.x, add.y, add.z)
                guard peak > 0.002 else { continue }
                // 加亮疊色；在透明處補上對應的 alpha，光暈才看得見
                let alpha = max(out[i].w, min(1, peak))
                out[i] = SIMD4(out[i].x + add.x, out[i].y + add.y, out[i].z + add.z, alpha)
            }
        }

        var pixels = [UInt8](repeating: 0, count: outW * outH * 4)
        for i in 0..<out.count {
            let a = min(1, max(0, out[i].w))
            for k in 0..<3 { pixels[i * 4 + k] = UInt8(min(a, max(0, out[i][k])) * 255 + 0.5) }
            pixels[i * 4 + 3] = UInt8(a * 255 + 0.5)
        }
        return Bitmap(width: outW, height: outH, pixels: pixels)
    }

    /// 腳下柔和的接觸陰影，讓建築「坐」在地面上。形狀跟著佔地走。
    private static func drawContactShadow(
        into color: inout [SIMD4<Float>], _ w: Int, _ h: Int, frame: Frame, unit: Float, footprint: [IsleTile]
    ) {
        for y in 0..<h {
            // 地面座標：a = x - z，b = x + z
            let b: Float = (Float(y) / unit - frame.above) / tileHalfHeight
            for x in 0..<w {
                let a: Float = (Float(x) / unit - frame.left) / tileHalfWidth
                let gx = (a + b) / 2, gz = (b - a) / 2
                var nearest: Float = 9
                for cell in footprint {
                    let dx = max(0, abs(gx - Float(cell.x)) - 0.34), dz = max(0, abs(gz - Float(cell.y)) - 0.34)
                    nearest = min(nearest, dx * dx + dz * dz)
                }
                guard nearest < 0.0256 else { continue }
                let fade: Float = 1 - nearest.squareRoot() / 0.16
                color[y * w + x] = SIMD4(0.02, 0.05, 0.08, 1) * (0.36 * fade * fade)
            }
        }
    }

    /// 兩次方框模糊，近似高斯。
    /// 索引刻意先算成 Int：向量加減和索引寫在同一行，Xcode 26.6 會因型別推斷逾時而編譯失敗。
    private static func blurred(_ source: [V3], _ w: Int, _ h: Int, _ radius: Int) -> [V3] {
        var current = source
        var next = source
        let inv = 1 / Float(radius * 2 + 1)
        for _ in 0..<2 {
            for y in 0..<h {
                var sum = V3.zero
                let row = y * w
                for x in -radius...radius {
                    let column: Int = min(w - 1, max(0, x))
                    sum += current[row + column]
                }
                for x in 0..<w {
                    next[row + x] = sum * inv
                    let entering: Int = min(w - 1, x + radius + 1)
                    let leaving: Int = max(0, x - radius)
                    let change: V3 = current[row + entering] - current[row + leaving]
                    sum += change
                }
            }
            for x in 0..<w {
                var sum = V3.zero
                for y in -radius...radius {
                    let line: Int = min(h - 1, max(0, y))
                    sum += next[line * w + x]
                }
                for y in 0..<h {
                    current[y * w + x] = sum * inv
                    let entering: Int = min(h - 1, y + radius + 1)
                    let leaving: Int = max(0, y - radius)
                    let change: V3 = next[entering * w + x] - next[leaving * w + x]
                    sum += change
                }
            }
        }
        return current
    }
}
