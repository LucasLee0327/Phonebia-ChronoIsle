import UIKit

/// 3D 場景的天空與光線設定：漸層、日月光暈與星星。
enum IsleSkyPainter {
    struct Palette {
        var top: UIColor
        var middle: UIColor
        var bottom: UIColor
        var sun: UIColor
        var sunIntensity: CGFloat
        var ambient: UIColor
        var ambientIntensity: CGFloat
        var environmentIntensity: CGFloat
    }

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: a)
    }

    static func palette(for time: ResolvedTimeOfDay) -> Palette {
        switch time {
        case .dawn:
            return Palette(
                top: rgb(0.34, 0.36, 0.66), middle: rgb(0.88, 0.58, 0.66), bottom: rgb(1.0, 0.82, 0.68),
                sun: rgb(1.0, 0.84, 0.70), sunIntensity: 900,
                ambient: rgb(0.78, 0.68, 0.82), ambientIntensity: 330, environmentIntensity: 0.7
            )
        case .day:
            return Palette(
                top: rgb(0.22, 0.52, 0.92), middle: rgb(0.48, 0.74, 0.98), bottom: rgb(0.83, 0.95, 1.0),
                sun: rgb(1.0, 0.96, 0.86), sunIntensity: 1000,
                ambient: rgb(0.82, 0.90, 1.0), ambientIntensity: 320, environmentIntensity: 0.62
            )
        case .dusk:
            return Palette(
                top: rgb(0.20, 0.17, 0.42), middle: rgb(0.74, 0.32, 0.46), bottom: rgb(1.0, 0.68, 0.36),
                sun: rgb(1.0, 0.76, 0.54), sunIntensity: 940,
                ambient: rgb(0.66, 0.56, 0.78), ambientIntensity: 400, environmentIntensity: 0.65
            )
        case .night:
            return Palette(
                top: rgb(0.03, 0.05, 0.13), middle: rgb(0.08, 0.13, 0.28), bottom: rgb(0.18, 0.24, 0.44),
                sun: rgb(0.62, 0.76, 1.0), sunIntensity: 520,
                ambient: rgb(0.40, 0.50, 0.78), ambientIntensity: 420, environmentIntensity: 0.55
            )
        }
    }

    private static func fillGradient(_ context: CGContext, _ colors: [UIColor], _ stops: [CGFloat], height: CGFloat) {
        let list = colors.map(\.cgColor) as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: list, locations: stops) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: height), options: [])
    }

    private static func halo(_ context: CGContext, at center: CGPoint, radius: CGFloat, color: UIColor, strength: CGFloat) {
        let list = [color.withAlphaComponent(strength), color.withAlphaComponent(strength * 0.35), color.withAlphaComponent(0)]
            .map(\.cgColor) as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: list, locations: [0, 0.4, 1]) else { return }
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    /// 依畫面比例畫，直式滿版時月亮才不會被拉成橢圓。
    static func backdrop(for time: ResolvedTimeOfDay, filling view: CGSize = CGSize(width: 390, height: 340)) -> UIImage {
        let ratio = max(0.5, min(2.4, view.height / max(1, view.width)))
        let size = CGSize(width: 390, height: (390 * ratio).rounded())
        let sky = palette(for: time)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let context = ctx.cgContext
            fillGradient(context, [sky.top, sky.middle, sky.bottom], [0, 0.55, 1], height: size.height)
            switch time {
            case .night, .dawn:
                let count = Int(CGFloat(time == .night ? 90 : 22) * size.height / 340)
                for i in 0..<count {
                    let x = CGFloat(IsleScenery.noise(i, 101)) * size.width
                    let y = CGFloat(IsleScenery.noise(i, 202)) * size.height * (time == .night ? 0.95 : 0.35)
                    let r = 0.45 + CGFloat(IsleScenery.noise(i, 303)) * 0.85
                    let alpha = (0.30 + 0.65 * CGFloat(IsleScenery.noise(i, 404))) * (time == .night ? 1 : 0.5)
                    context.setFillColor(UIColor(red: 0.92, green: 0.95, blue: 1, alpha: alpha).cgColor)
                    context.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                }
            case .day, .dusk:
                break
            }
            switch time {
            case .night:
                let moon = CGPoint(x: size.width * 0.86, y: size.height * 0.27)
                halo(context, at: moon, radius: 70, color: rgb(0.72, 0.82, 1.0), strength: 0.34)
                context.setFillColor(rgb(0.97, 0.96, 0.88).cgColor)
                context.fillEllipse(in: CGRect(x: moon.x - 13, y: moon.y - 13, width: 26, height: 26))
                context.setFillColor(rgb(0.86, 0.85, 0.80, 0.8).cgColor)
                for (dx, dy, r) in [(CGFloat(-4), CGFloat(-3), CGFloat(3)), (4, 3, 2.2), (-1, 6, 1.7), (5, -5, 1.5)] {
                    context.fillEllipse(in: CGRect(x: moon.x + dx - r, y: moon.y + dy - r, width: r * 2, height: r * 2))
                }
            case .day:
                halo(context, at: CGPoint(x: size.width * 0.90, y: size.height * 0.10), radius: 170, color: rgb(1.0, 0.99, 0.92), strength: 0.8)
            case .dawn:
                halo(context, at: CGPoint(x: size.width * 0.12, y: size.height * 0.86), radius: 190, color: rgb(1.0, 0.90, 0.66), strength: 0.8)
            case .dusk:
                halo(context, at: CGPoint(x: size.width * 0.88, y: size.height * 0.82), radius: 190, color: rgb(1.0, 0.80, 0.42), strength: 0.8)
            }
        }
    }

    /// 給金屬與玻璃反射用的環境圖（經緯展開）。
    static func environment(for time: ResolvedTimeOfDay) -> UIImage {
        let size = CGSize(width: 128, height: 64)
        let sky = palette(for: time)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            fillGradient(ctx.cgContext, [sky.top, sky.middle, sky.bottom, sky.middle], [0, 0.35, 0.55, 1], height: size.height)
        }
    }
}
