import SpriteKit
import SwiftUI
import UIKit

/// 微縮圖快取。畫一張約數毫秒，圖鑑捲動與 2.5D 場景共用同一份結果。
public final class IsleMiniatureCache: @unchecked Sendable {
    public static let shared = IsleMiniatureCache()

    public static let stillScale: Float = 3
    public static let animatedScale: Float = 2

    /// 一點一格的不透明遮罩，2.5D 點擊用它判斷是否真的點在建築上。
    private final class Mask {
        let width: Int
        let height: Int
        let solid: [Bool]
        init(_ bitmap: IsleMiniatureRenderer.Bitmap, scale: Int) {
            let width = bitmap.width / scale, height = bitmap.height / scale
            self.width = width
            self.height = height
            solid = (0..<(width * height)).map { i in
                let x = i % width * scale + scale / 2, y = i / width * scale + scale / 2
                return bitmap.pixels[(y * bitmap.width + x) * 4 + 3] > 128
            }
        }
    }

    private let masks = NSCache<NSString, Mask>()
    private let stills = NSCache<NSString, UIImage>()
    private let loops = NSCache<NSString, Loop>()

    private let backdrops = NSCache<NSString, UIImage>()

    /// 2.5D 海島底圖的取景範圍。
    public static let islandFrame = IsleMiniatureRenderer.Frame(halfWidth: 232, above: 166, below: 142)

    /// 擴建的島最大 7×7，取景範圍比較寬。
    public static func islandFrame(_ shape: IsleShape) -> IsleMiniatureRenderer.Frame {
        shape == .square ? islandFrame : IsleMiniatureRenderer.Frame(halfWidth: 316, above: 182, below: 182)
    }

    public func seaIsland(_ shape: IsleShape = .square, time: ResolvedTimeOfDay) -> UIImage? {
        let key = "island|\(shape.rawValue)|\(time.rawValue)" as NSString
        if let hit = backdrops.object(forKey: key) { return hit }
        guard let image = Self.image(
            IsleScenery.seaIsland(shape: shape, time: time).fixed, time: time,
            frame: Self.islandFrame(shape), scale: 2, contactShadow: false
        ) else { return nil }
        backdrops.setObject(image, forKey: key)
        return image
    }

    public func cachedSeaIsland(_ shape: IsleShape, time: ResolvedTimeOfDay) -> UIImage? {
        backdrops.object(forKey: "island|\(shape.rawValue)|\(time.rawValue)" as NSString)
    }

    /// 2.5D 木橋的取景範圍。
    public static let bridgeFrame = IsleMiniatureRenderer.Frame(halfWidth: 176, above: 106, below: 106)

    public func seaBridge(_ bridge: IsleBridge, time: ResolvedTimeOfDay) -> UIImage? {
        let key = "bridge|\(bridge.alongX)|\(bridge.length)|\(time.rawValue)" as NSString
        if let hit = backdrops.object(forKey: key) { return hit }
        guard let image = Self.image(
            IsleScenery.bridge(length: bridge.length, alongX: bridge.alongX, footing: -0.45, time: time).fixed, time: time,
            frame: Self.bridgeFrame, scale: 2, contactShadow: false
        ) else { return nil }
        backdrops.setObject(image, forKey: key)
        return image
    }

    /// 把整個群島合成一張圖（明信片、年度回顧）。請在背景執行緒呼叫。
    public func islandSnapshot(buildings: [IsleBuildingInstance], lands: [IsleLand] = [.home], time: ResolvedTimeOfDay) -> UIImage? {
        guard !lands.isEmpty else { return nil }
        let frame = IsleMiniatureRenderer.Frame.building
        let pitch = IsleGeometry.seaPitch
        func screen(_ spot: (x: Float, z: Float)) -> CGPoint {
            CGPoint(
                x: CGFloat((spot.x - spot.z) * IsleMiniatureRenderer.tileHalfWidth),
                y: CGFloat((spot.x + spot.z) * IsleMiniatureRenderer.tileHalfHeight)
            )
        }
        func rect(_ foot: CGPoint, _ frame: IsleMiniatureRenderer.Frame) -> CGRect {
            CGRect(
                x: foot.x - CGFloat(frame.halfWidth), y: foot.y - CGFloat(frame.above),
                width: CGFloat(frame.width), height: CGFloat(frame.height)
            )
        }
        let grounds = lands.map { rect(screen(IsleGeometry.position(of: $0.plot, pitch: pitch)), Self.islandFrame($0.shape)) }
        let canvas = grounds.dropFirst().reduce(grounds[0]) { $0.union($1) }
        let format = UIGraphicsImageRendererFormat()
        // 群島越大，每點像素越少，成品大小與記憶體維持在差不多的水準
        format.scale = max(1, min(3, 2200 / canvas.width))
        format.opaque = false
        let standing = buildings
            .filter { item in !item.isInWarehouse && lands.contains { $0.contains(item.tile) } }
            .sorted { a, b in
                let p = a.tile, q = b.tile
                return (p.localX + p.localY, p.localX) < (q.localX + q.localY, q.localX)
            }
        return UIGraphicsImageRenderer(size: canvas.size, format: format).image { context in
            context.cgContext.translateBy(x: -canvas.minX, y: -canvas.minY)
            for (land, ground) in zip(lands, grounds) { seaIsland(land.shape, time: time)?.draw(in: ground) }
            for bridge in IsleGeometry.bridges(between: lands, pitch: pitch) {
                let foot = screen((bridge.x, bridge.z))
                seaBridge(bridge, time: time)?.draw(in: rect(foot, Self.bridgeFrame))
            }
            for item in standing {
                let foot = screen(IsleGeometry.position(of: item.tile, pitch: pitch))
                still(for: item, time: time)?.draw(in: rect(foot, frame))
            }
        }
    }

    public func sailboat(sail: String, time: ResolvedTimeOfDay) -> UIImage? {
        let key = "boat|\(sail)|\(time.rawValue)" as NSString
        if let hit = backdrops.object(forKey: key) { return hit }
        guard let image = Self.image(IsleScenery.sailboat(sail: sail).fixed, time: time, frame: .building, scale: 2, contactShadow: false) else { return nil }
        backdrops.setObject(image, forKey: key)
        return image
    }

    private init() {
        backdrops.countLimit = 48
        masks.countLimit = 160
        stills.countLimit = 220
        // 群島擴建後同時上場的款式變多；同款共用同一份影格
        loops.countLimit = 48
    }

    /// 外觀只取決於造型與狀態，不看座標；同款建築共用圖片。
    public static func artKey(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> String {
        if instance.isGiftBox { return "gift|\(time.rawValue)" }
        return "\(instance.definition.key)|\(instance.isRuined ? "ruin" : "ok")|\(time.rawValue)"
    }

    public func still(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> UIImage? {
        let key = Self.artKey(for: instance, time: time) as NSString
        if let hit = stills.object(forKey: key) { return hit }
        let model = IsleBlueprints.model(for: instance, time: time)
        let bitmap = IsleMiniatureRenderer.render(model.triangles(), time: time, scale: Self.stillScale)
        masks.setObject(Mask(bitmap, scale: Int(Self.stillScale)), forKey: key)
        guard let image = Self.image(bitmap, scale: Self.stillScale) else { return nil }
        stills.setObject(image, forKey: key)
        return image
    }

    public func cachedStill(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> UIImage? {
        stills.object(forKey: Self.artKey(for: instance, time: time) as NSString)
    }

    /// 逐格動畫。影格裁到有內容的範圍，記憶體約省一半。
    public final class Loop: @unchecked Sendable {
        public let frames: [UIImage]
        public let secondsPerFrame: Double
        /// 影格在取景框內的位置（點，左上原點）。
        public let rect: CGRect
        /// 同款建築共用貼圖，蓋得再多也不會重複佔記憶體。只在主執行緒使用。
        @MainActor private(set) lazy var textures: [SKTexture] = frames.map { SKTexture(image: $0) }

        init(frames: [UIImage], secondsPerFrame: Double, rect: CGRect) {
            self.frames = frames
            self.secondsPerFrame = secondsPerFrame
            self.rect = rect
        }
    }

    /// 一格一格畫的影格數：約每秒 11 格，慢速長循環封頂 48 格。
    static func frameCount(loopSeconds: Double, palindrome: Bool) -> Int {
        let full = max(12, min(48, Int((loopSeconds * 11).rounded())))
        return palindrome ? full / 2 + 1 : full
    }

    /// 需要逐格播放的建築才有回傳值。請在背景執行緒呼叫。
    public func loop(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> Loop? {
        let model = IsleBlueprints.model(for: instance, time: time)
        guard model.isAnimated, model.bobHeight == nil else { return nil }
        let key = Self.artKey(for: instance, time: time) as NSString
        if let hit = loops.object(forKey: key) { return hit }

        let count = Self.frameCount(loopSeconds: model.loopSeconds, palindrome: model.isPalindrome)
        // 對稱動作的影格走 0...半圈，再倒著播回來
        let step = model.isPalindrome ? 0.5 / Float(count - 1) : 1 / Float(count)
        let bitmaps = (0..<count).map {
            IsleMiniatureRenderer.render(model.triangles(phase: Float($0) * step), time: time, scale: Self.animatedScale)
        }
        guard let bounds = IsleMiniatureRenderer.Bitmap.contentBounds(of: bitmaps) else { return nil }
        var frames = bitmaps.compactMap { Self.image($0.cropped(to: bounds), scale: Self.animatedScale) }
        if model.isPalindrome { frames += frames.dropFirst().dropLast().reversed() }
        guard frames.count > 1 else { return nil }
        let k = CGFloat(Self.animatedScale)
        let result = Loop(
            frames: frames,
            secondsPerFrame: model.loopSeconds / Double(frames.count),
            rect: CGRect(x: CGFloat(bounds.x) / k, y: CGFloat(bounds.y) / k, width: CGFloat(bounds.width) / k, height: CGFloat(bounds.height) / k)
        )
        loops.setObject(result, forKey: key)
        return result
    }

    /// 上下浮動的建築拆成「底座」與「浮動」兩層。
    public func bobLayers(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> (base: UIImage, floating: UIImage, height: CGFloat, seconds: Double)? {
        let model = IsleBlueprints.model(for: instance, time: time)
        guard let height = model.bobHeight else { return nil }
        let key = Self.artKey(for: instance, time: time)
        func layer(_ suffix: String, _ triangles: @autoclosure () -> [IsleTriangle], shadow: Bool) -> UIImage? {
            let layerKey = "\(key)|\(suffix)" as NSString
            if let hit = stills.object(forKey: layerKey) { return hit }
            guard let image = Self.image(triangles(), time: time, scale: Self.stillScale, contactShadow: shadow) else { return nil }
            stills.setObject(image, forKey: layerKey)
            return image
        }
        var floatingOnly = model
        floatingOnly.fixed = []
        guard let base = layer("base", model.fixed, shadow: true),
              let floating = layer("float", floatingOnly.triangles(), shadow: false) else { return nil }
        return (base, floating, CGFloat(height * IsleMiniatureRenderer.heightScale), model.loopSeconds)
    }

    /// `point` 以模型原點為中心、y 朝上（SpriteKit 座標）。手指比游標粗，所以周圍 4 點內都算。
    public func isSolid(_ point: CGPoint, instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> Bool {
        let key = Self.artKey(for: instance, time: time) as NSString
        if masks.object(forKey: key) == nil {
            stills.removeObject(forKey: key)
            _ = still(for: instance, time: time)
        }
        guard let mask = masks.object(forKey: key) else { return false }
        let frame = IsleMiniatureRenderer.Frame.building
        let cx = Int((point.x + CGFloat(frame.halfWidth)).rounded()), cy = Int((CGFloat(frame.above) - point.y).rounded())
        for dy in stride(from: -4, through: 4, by: 2) {
            for dx in stride(from: -4, through: 4, by: 2) {
                let x = cx + dx, y = cy + dy
                if x >= 0, y >= 0, x < mask.width, y < mask.height, mask.solid[y * mask.width + x] { return true }
            }
        }
        return false
    }

    static func image(_ bitmap: IsleMiniatureRenderer.Bitmap, scale: Float) -> UIImage? {
        bitmap.makeCGImage().map { UIImage(cgImage: $0, scale: CGFloat(scale), orientation: .up) }
    }

    static func image(
        _ triangles: [IsleTriangle], time: ResolvedTimeOfDay,
        frame: IsleMiniatureRenderer.Frame = .building, scale: Float, contactShadow: Bool = true
    ) -> UIImage? {
        image(IsleMiniatureRenderer.render(triangles, time: time, frame: frame, scale: scale, contactShadow: contactShadow), scale: scale)
    }
}

/// SwiftUI 裡的建築微縮圖。未解鎖時只露出剪影，讓人想收集。
public struct IsleMiniatureView: View {
    private let instance: IsleBuildingInstance
    private let time: ResolvedTimeOfDay
    private let silhouette: Bool
    @State private var image: UIImage?

    public init(definition: IsleBuildingDefinition, time: ResolvedTimeOfDay = .day, silhouette: Bool = false, ruined: Bool = false) {
        self.init(
            instance: IsleBuildingInstance(buildingKey: definition.key, gridX: 0, gridY: 0, isRuined: ruined),
            time: time, silhouette: silhouette
        )
    }

    public init(instance: IsleBuildingInstance, time: ResolvedTimeOfDay = .day, silhouette: Bool = false) {
        self.instance = instance
        self.time = time
        self.silhouette = silhouette
    }

    private var artKey: String { IsleMiniatureCache.artKey(for: instance, time: time) }

    public var body: some View {
        Group {
            if let shown = IsleMiniatureCache.shared.cachedStill(for: instance, time: time) ?? image {
                if silhouette {
                    Image(uiImage: shown)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color.black.opacity(0.55))
                } else {
                    Image(uiImage: shown)
                        .resizable()
                        .scaledToFit()
                }
            } else {
                Color.clear
            }
        }
        .task(id: artKey) {
            let target = instance, time = time
            image = await Task.detached(priority: .userInitiated) {
                IsleMiniatureCache.shared.still(for: target, time: time)
            }.value
        }
        .accessibilityHidden(true)
    }
}
