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
    private let portraits = NSCache<NSString, UIImage>()
    private let loops = NSCache<NSString, Loop>()

    private let backdrops = NSCache<NSString, UIImage>()

    // MARK: - 板塊

    /// 一塊板塊的 2.5D 圖：整片地面一張，需要和建築排前後的高台與樹林一格一張。
    public final class PlateArt: @unchecked Sendable {
        public struct Piece: Sendable {
            public let image: UIImage
            /// 圖片相對於原點的位置（點，y 朝下）。
            public let rect: CGRect
        }
        public let ground: Piece
        /// 以板塊內的座標為鍵。
        public let pieces: [IsleTile: Piece]

        init(ground: Piece, pieces: [IsleTile: Piece]) {
            self.ground = ground
            self.pieces = pieces
        }
    }

    private static let plateFrame = IsleMiniatureRenderer.Frame(halfWidth: 306, above: 190, below: 180)
    private let plates = NSCache<NSString, PlateArt>()
    private let plateLock = NSLock()

    /// 板塊越多每塊畫得越省，記憶體才不會隨島變大一直長。
    private static func plateScale(count: Int) -> Float { count <= 9 ? 2 : count <= 18 ? 1.5 : 1.25 }

    private static func plateKey(_ terrain: IsleTerrain, _ scale: Float) -> NSString { "\(terrain.artKey)|\(scale)" as NSString }

    public func cachedPlate(_ land: IsleLand, in lands: [IsleLand], time: ResolvedTimeOfDay) -> PlateArt? {
        let terrain = IsleTerrain(land, in: IsleGroundMap(lands), time: time)
        return plates.object(forKey: Self.plateKey(terrain, Self.plateScale(count: lands.count)))
    }

    /// 請在背景執行緒呼叫。一次只畫一塊：畫的時候需要不少暫存記憶體。
    public func plate(_ land: IsleLand, in lands: [IsleLand], time: ResolvedTimeOfDay) -> PlateArt? {
        let map = IsleGroundMap(lands), terrain = IsleTerrain(land, in: map, time: time)
        let scale = Self.plateScale(count: lands.count), key = Self.plateKey(terrain, scale)
        plateLock.lock()
        defer { plateLock.unlock() }
        if let hit = plates.object(forKey: key) { return hit }
        func piece(_ model: IsleModel, _ frame: IsleMiniatureRenderer.Frame, _ scale: Float, _ shadow: Int) -> PlateArt.Piece? {
            let bitmap = IsleMiniatureRenderer.render(
                model.triangles(), time: time, frame: frame, scale: scale, footprint: [], shadowDetail: shadow
            )
            guard let bounds = IsleMiniatureRenderer.Bitmap.contentBounds(of: [bitmap]),
                  let image = Self.image(bitmap.cropped(to: bounds), scale: scale) else { return nil }
            let k = CGFloat(scale)
            return PlateArt.Piece(image: image, rect: CGRect(
                x: CGFloat(bounds.x) / k - CGFloat(frame.left), y: CGFloat(bounds.y) / k - CGFloat(frame.above),
                width: CGFloat(bounds.width) / k, height: CGFloat(bounds.height) / k
            ))
        }
        guard let ground = piece(terrain.model(.sea, tall: false), Self.plateFrame, scale, 1024) else { return nil }
        var pieces: [IsleTile: PlateArt.Piece] = [:]
        for tile in land.allTiles where IsleTerrain.needsSorting(tile, in: map) {
            pieces[IsleTile(tile.localX, tile.localY)] = piece(terrain.standalone(tile), .building, scale, 288)
        }
        let art = PlateArt(ground: ground, pieces: pieces)
        plates.setObject(art, forKey: key)
        return art
    }

    /// 把整座島合成一張圖（明信片、年度回顧）。請在背景執行緒呼叫。
    public func islandSnapshot(buildings: [IsleBuildingInstance], lands: [IsleLand] = [.home], time: ResolvedTimeOfDay, maxPixels: CGFloat = 2200) -> UIImage? {
        guard !lands.isEmpty else { return nil }
        let map = IsleGroundMap(lands)
        func screen(_ spot: (x: Float, z: Float), level: Int = 0) -> CGPoint {
            CGPoint(
                x: CGFloat((spot.x - spot.z) * IsleMiniatureRenderer.tileHalfWidth),
                y: CGFloat((spot.x + spot.z) * IsleMiniatureRenderer.tileHalfHeight - Float(level) * IsleGeometry.levelHeight * IsleMiniatureRenderer.heightScale)
            )
        }
        func rect(_ foot: CGPoint, _ frame: IsleMiniatureRenderer.Frame) -> CGRect {
            CGRect(
                x: foot.x - CGFloat(frame.left), y: foot.y - CGFloat(frame.above),
                width: CGFloat(frame.width), height: CGFloat(frame.height)
            )
        }
        let ordered = lands.sorted { ($0.plot.x + $0.plot.y, $0.plot.x) < ($1.plot.x + $1.plot.y, $1.plot.x) }
        var arts: [IslePlot: PlateArt] = [:]
        for land in ordered { arts[land.plot] = plate(land, in: lands, time: time) }
        let grounds = ordered.compactMap { land -> CGRect? in
            let c = screen(IsleGeometry.position(of: land.plot))
            return arts[land.plot]?.ground.rect.offsetBy(dx: c.x, dy: c.y)
        }
        guard let first = grounds.first else { return nil }
        // 後排的高樓可能超出地面的範圍
        let canvas = grounds.dropFirst().reduce(first) { $0.union($1) }.union(CGRect(x: first.midX, y: first.minY - 46, width: 1, height: 1))
        let format = UIGraphicsImageRendererFormat()
        // 島越大，每點像素越少，成品大小與記憶體維持在差不多的水準
        format.scale = min(3, maxPixels / canvas.width)
        format.opaque = false
        let standing = buildings.filter { !$0.isInWarehouse && map.owns($0.tile.plot) }
        let byID = Dictionary(standing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let order = IsleDepthOrder.order(buildings: standing, lands: lands)
        return UIGraphicsImageRenderer(size: canvas.size, format: format).image { context in
            context.cgContext.translateBy(x: -canvas.minX, y: -canvas.minY)
            for land in ordered {
                guard let ground = arts[land.plot]?.ground else { continue }
                let c = screen(IsleGeometry.position(of: land.plot))
                ground.image.draw(in: ground.rect.offsetBy(dx: c.x, dy: c.y))
            }
            for piece in order {
                switch piece {
                case .path: continue
                case .terrain(let tile):
                    guard let part = arts[tile.plot]?.pieces[IsleTile(tile.localX, tile.localY)] else { continue }
                    let c = screen(IsleGeometry.position(of: tile))
                    part.image.draw(in: part.rect.offsetBy(dx: c.x, dy: c.y))
                case .building(let id, let front):
                    guard let item = byID[id] else { continue }
                    let c = screen(IsleGeometry.position(of: item.tile), level: map.level(item.tile))
                    still(for: item, time: time, front: front)?.draw(in: rect(c, Self.frame(for: item)))
                }
            }
        }
    }

    public func sailboat(sail: String, time: ResolvedTimeOfDay) -> UIImage? {
        let key = "boat|\(sail)|\(time.rawValue)" as NSString
        if let hit = backdrops.object(forKey: key) { return hit }
        guard let image = Self.image(IsleScenery.sailboat(sail: sail).fixed, time: time, frame: .building, scale: 2) else { return nil }
        backdrops.setObject(image, forKey: key)
        return image
    }

    private init() {
        backdrops.countLimit = 24
        plates.countLimit = 44
        masks.countLimit = 260
        // 圖鑑有兩百多棟，捲一輪不用重畫
        stills.countLimit = 320
        portraits.countLimit = 260
        // 群島擴建後同時上場的款式變多；同款共用同一份影格
        loops.countLimit = 48
    }

    /// 造型與狀態，不含座標與方向；同款建築共用網格。
    public static func artKey(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> String {
        if instance.isGiftBox { return "gift\(instance.footprint.rawValue)|\(time.rawValue)" }
        return "\(instance.definition.key)|\(instance.isRuined ? "ruin" : "ok")|\(time.rawValue)"
    }

    /// 2.5D 圖片的鍵：方向不同就是不同張圖。
    public static func imageKey(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay, front: Bool = false) -> String {
        "\(instance.turn)\(front ? "f" : "")|\(artKey(for: instance, time: time))"
    }

    /// 裝得下整棟的取景框；原點是基準格中心的地面。
    static func frame(for instance: IsleBuildingInstance) -> IsleMiniatureRenderer.Frame {
        .covering(instance.footprint.cells(turn: instance.turn))
    }

    /// `front` 只畫直角形建築靠前的那一段。
    public func still(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay, front: Bool = false) -> UIImage? {
        let key = Self.imageKey(for: instance, time: time, front: front) as NSString
        if let hit = stills.object(forKey: key) { return hit }
        let bitmap = Self.render(IsleBlueprints.model(for: instance, time: time).triangles(), instance, time, Self.stillScale, front: front)
        if !front { masks.setObject(Mask(bitmap, scale: Int(Self.stillScale)), forKey: key) }
        guard let image = Self.image(bitmap, scale: Self.stillScale) else { return nil }
        stills.setObject(image, forKey: key)
        return image
    }

    private static func render(
        _ triangles: [IsleTriangle], _ instance: IsleBuildingInstance, _ time: ResolvedTimeOfDay, _ scale: Float,
        front: Bool = false, shadow: Bool = true
    ) -> IsleMiniatureRenderer.Bitmap {
        IsleMiniatureRenderer.render(
            triangles, time: time, frame: frame(for: instance), scale: scale,
            footprint: shadow ? instance.footprint.cells(turn: instance.turn) : [],
            frontEdge: front ? instance.footprint.frontEdge(turn: instance.turn) : nil
        )
    }

    public func cachedStill(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> UIImage? {
        stills.object(forKey: Self.imageKey(for: instance, time: time) as NSString)
    }

    private static func portraitKey(_ instance: IsleBuildingInstance, _ time: ResolvedTimeOfDay, _ large: Bool) -> NSString {
        "\(imageKey(for: instance, time: time))|\(large ? "large" : "card")" as NSString
    }

    public func cachedPortrait(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay, large: Bool) -> UIImage? {
        portraits.object(forKey: Self.portraitKey(instance, time, large))
    }

    /// 卡片上用的圖：裁掉四周空白，建築才會占滿卡片。小建築保留一點邊，看得出比大建築小。
    public func portrait(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay, large: Bool) -> UIImage? {
        let key = Self.portraitKey(instance, time, large)
        if let hit = portraits.object(forKey: key) { return hit }
        let scale: Float = large ? 7 : 4
        let bitmap = Self.render(IsleBlueprints.model(for: instance, time: time).triangles(), instance, time, scale)
        guard let content = IsleMiniatureRenderer.Bitmap.contentBounds(of: [bitmap]) else { return nil }
        let margin = Int(scale * 3)
        let width = min(bitmap.width, max(content.width + margin * 2, Int(scale * 80)))
        let height = min(bitmap.height, max(content.height + margin * 2, Int(scale * 70)))
        let left = content.x + content.width / 2 - width / 2
        let top = content.y + content.height + margin - height
        let x = min(max(0, left), bitmap.width - width)
        let y = min(max(0, top), bitmap.height - height)
        guard let image = Self.image(bitmap.cropped(to: (x, y, width, height)), scale: scale) else { return nil }
        portraits.setObject(image, forKey: key)
        return image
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
    public func loop(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay, front: Bool = false) -> Loop? {
        let model = IsleBlueprints.model(for: instance, time: time)
        // 只上下浮動的用兩層圖就好；直角形要切前後段，一律逐格畫
        guard model.isAnimated, model.bobHeight == nil || instance.footprint == .corner else { return nil }
        let key = Self.imageKey(for: instance, time: time, front: front) as NSString
        if let hit = loops.object(forKey: key) { return hit }

        let count = Self.frameCount(loopSeconds: model.loopSeconds, palindrome: model.isPalindrome)
        // 對稱動作的影格走 0...半圈，再倒著播回來
        let step = model.isPalindrome ? 0.5 / Float(count - 1) : 1 / Float(count)
        let bitmaps = (0..<count).map {
            Self.render(model.triangles(phase: Float($0) * step), instance, time, Self.animatedScale, front: front)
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
        guard instance.footprint != .corner, let height = model.bobHeight else { return nil }
        let key = Self.imageKey(for: instance, time: time)
        func layer(_ suffix: String, _ triangles: @autoclosure () -> [IsleTriangle], shadow: Bool) -> UIImage? {
            let layerKey = "\(key)|\(suffix)" as NSString
            if let hit = stills.object(forKey: layerKey) { return hit }
            guard let image = Self.image(Self.render(triangles(), instance, time, Self.stillScale, shadow: shadow), scale: Self.stillScale) else { return nil }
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
        let key = Self.imageKey(for: instance, time: time) as NSString
        if masks.object(forKey: key) == nil {
            stills.removeObject(forKey: key)
            _ = still(for: instance, time: time)
        }
        guard let mask = masks.object(forKey: key) else { return false }
        let frame = Self.frame(for: instance)
        let cx = Int((point.x + CGFloat(frame.left)).rounded()), cy = Int((CGFloat(frame.above) - point.y).rounded())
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
        _ triangles: [IsleTriangle], time: ResolvedTimeOfDay, frame: IsleMiniatureRenderer.Frame, scale: Float
    ) -> UIImage? {
        image(IsleMiniatureRenderer.render(triangles, time: time, frame: frame, scale: scale, footprint: []), scale: scale)
    }
}

extension IsleMiniatureRenderer.Bitmap {
    func makeCGImage() -> CGImage? {
        guard width > 0, height > 0, let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}

/// SwiftUI 裡的建築微縮圖。未解鎖時只露出剪影，讓人想收集。
public struct IsleMiniatureView: View {
    private let instance: IsleBuildingInstance
    private let time: ResolvedTimeOfDay
    private let silhouette: Bool
    private let large: Bool
    @State private var image: UIImage?

    public init(definition: IsleBuildingDefinition, time: ResolvedTimeOfDay = .day, silhouette: Bool = false, ruined: Bool = false, large: Bool = false) {
        self.init(
            instance: IsleBuildingInstance(buildingKey: definition.key, gridX: 0, gridY: 0, isRuined: ruined),
            time: time, silhouette: silhouette, large: large
        )
    }

    public init(instance: IsleBuildingInstance, time: ResolvedTimeOfDay = .day, silhouette: Bool = false, large: Bool = false) {
        self.instance = instance
        self.time = time
        self.silhouette = silhouette
        self.large = large
    }

    private var artKey: String { IsleMiniatureCache.imageKey(for: instance, time: time) }

    public var body: some View {
        Group {
            if let shown = IsleMiniatureCache.shared.cachedPortrait(for: instance, time: time, large: large) ?? image {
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
            let target = instance, time = time, large = large
            image = await Task.detached(priority: .userInitiated) {
                IsleMiniatureCache.shared.portrait(for: target, time: time, large: large)
            }.value
        }
        .accessibilityHidden(true)
    }
}
