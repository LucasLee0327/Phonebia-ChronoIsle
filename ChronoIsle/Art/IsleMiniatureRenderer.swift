import CoreGraphics
import Foundation

/// 把藍圖畫成 2.5D 等角微縮圖的小型軟體繪圖器：有深度緩衝、平滑光影與夜間光暈。
/// 2.5D 海島、圖鑑縮圖、開箱卡與明信片共用，不需要 GPU 場景，也能在單元測試裡直接驗證像素。
public enum IsleMiniatureRenderer {
    /// 等角投影：一格地塊寬 66、高 33（與 2.5D 場景相同）。
    public static let tileHalfWidth: Float = 33
    public static let tileHalfHeight: Float = 16.5
    public static let heightScale: Float = 42

    public struct Frame: Hashable, Sendable {
        /// 模型原點左右、上方、下方保留的點數。
        public var halfWidth: Float
        public var above: Float
        public var below: Float

        public static let building = Frame(halfWidth: 42, above: 92, below: 22)
        public var width: Float { halfWidth * 2 }
        public var height: Float { above + below }
        public init(halfWidth: Float, above: Float, below: Float) {
            self.halfWidth = halfWidth
            self.above = above
            self.below = below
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

        public func makeCGImage() -> CGImage? {
            guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
            return CGImage(
                width: width, height: height,
                bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
            )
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
    private static let sunDirection = isleUnit(V3(0.22, 0.86, 0.62))
    private static let supersample = 2

    public static func render(
        _ triangles: [IsleTriangle],
        time: ResolvedTimeOfDay,
        frame: Frame = .building,
        scale: Float = 3,
        contactShadow: Bool = true
    ) -> Bitmap {
        let ss = Float(supersample)
        let unit = scale * ss
        let outW = Int((frame.width * scale).rounded()), outH = Int((frame.height * scale).rounded())
        let w = outW * supersample, h = outH * supersample
        let count = w * h
        var color = [SIMD4<Float>](repeating: .zero, count: count)
        var glow = [V3](repeating: .zero, count: count)
        var depth = [Float](repeating: -.greatestFiniteMagnitude, count: count)
        let light = Light.resolve(time)

        func project(_ p: V3) -> V3 {
            V3(
                (frame.halfWidth + (p.x - p.z) * tileHalfWidth) * unit,
                (frame.above - p.y * heightScale + (p.x + p.z) * tileHalfHeight) * unit,
                isleDot(p, viewDirection)
            )
        }

        func shade(_ paint: IslePaint, _ n: V3) -> V3 {
            let base = V3(paint.r, paint.g, paint.b)
            let hemi = light.ground + (light.sky - light.ground) * (n.y * 0.5 + 0.5)
            let diffuse = max(0, isleDot(n, sunDirection))
            var out = base * (hemi + light.sun * diffuse)
            if paint.finish != .matte {
                let half = isleUnit(sunDirection + viewDirection)
                let sharp: Float = paint.finish == .metal ? 18 : 36
                let spec = pow(max(0, isleDot(n, half)), sharp) * (paint.finish == .metal ? 0.55 : 0.32)
                out += (paint.finish == .metal ? base : V3(repeating: 1)) * light.sun * (spec * 1.6)
            }
            return out + (base - out) * paint.glow
        }

        func raster(_ t: IsleTriangle, translucent: Bool) {
            let a = project(t.a), b = project(t.b), c = project(t.c)
            let area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            // 螢幕 y 朝下：正面（逆時針）面積為負
            guard area < -0.0001 else { return }
            let minX = max(0, Int(min(a.x, b.x, c.x))), maxX = min(w - 1, Int(max(a.x, b.x, c.x)) + 1)
            let minY = max(0, Int(min(a.y, b.y, c.y))), maxY = min(h - 1, Int(max(a.y, b.y, c.y)) + 1)
            guard minX <= maxX, minY <= maxY else { return }
            let flat = t.na == t.nb && t.nb == t.nc
            let flatColor = shade(t.paint, t.na)
            let ca = flat ? flatColor : shade(t.paint, isleUnit(t.na))
            let cb = flat ? flatColor : shade(t.paint, isleUnit(t.nb))
            let cc = flat ? flatColor : shade(t.paint, isleUnit(t.nc))
            let inv = 1 / area
            let emitted = V3(t.paint.r, t.paint.g, t.paint.b) * t.paint.glow
            for y in minY...maxY {
                let py = Float(y) + 0.5
                for x in minX...maxX {
                    let px = Float(x) + 0.5
                    let wb = ((px - a.x) * (c.y - a.y) - (py - a.y) * (c.x - a.x)) * inv
                    let wc = ((b.x - a.x) * (py - a.y) - (b.y - a.y) * (px - a.x)) * inv
                    let wa = 1 - wb - wc
                    if wa < -0.0005 || wb < -0.0005 || wc < -0.0005 { continue }
                    let z = a.z * wa + b.z * wb + c.z * wc
                    let i = y * w + x
                    if z <= depth[i] { continue }
                    let rgb = flat ? flatColor : ca * wa + cb * wb + cc * wc
                    if translucent {
                        let alpha = t.paint.alpha
                        let old = color[i]
                        color[i] = SIMD4(rgb * alpha, alpha) + old * (1 - alpha)
                        glow[i] = glow[i] * (1 - alpha * 0.5) + emitted * alpha
                    } else {
                        depth[i] = z
                        color[i] = SIMD4(rgb, 1)
                        glow[i] = emitted
                    }
                }
            }
        }

        if contactShadow {
            // 腳下柔和的接觸陰影，讓建築「坐」在地面上
            let cx = frame.halfWidth * unit, cy = frame.above * unit
            let rx = tileHalfWidth * 0.86 * unit, ry = tileHalfHeight * 0.86 * unit
            for y in max(0, Int(cy - ry))..<min(h, Int(cy + ry) + 1) {
                for x in max(0, Int(cx - rx))..<min(w, Int(cx + rx) + 1) {
                    let dx = (Float(x) - cx) / rx, dy = (Float(y) - cy) / ry
                    let d = dx * dx + dy * dy
                    if d < 1 { color[y * w + x] = SIMD4(0.02, 0.05, 0.08, 1) * (0.34 * (1 - d) * min(1, (1 - d) * 1.6)) }
                }
            }
        }

        var translucent: [(Float, IsleTriangle)] = []
        for t in triangles {
            if t.paint.alpha < 0.999 {
                translucent.append((isleDot(t.a + t.b + t.c, viewDirection), t))
            } else {
                raster(t, translucent: false)
            }
        }
        for (_, t) in translucent.sorted(by: { $0.0 < $1.0 }) { raster(t, translucent: true) }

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
