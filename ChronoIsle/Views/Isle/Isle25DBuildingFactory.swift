import SpriteKit
import UIKit

/// 2.5D 海島的建築節點。所有圖都在背景算好才上場，換時段或載入整座島時不會卡住畫面。
public enum Isle25DBuildingFactory {
    private enum Art {
        case still(UIImage)
        case floating(base: UIImage, top: UIImage, height: CGFloat, seconds: Double)
    }

    /// `front` 是直角形建築靠前的那一段，只有圖、沒有煙和光束。
    public static func makeNode(
        for instance: IsleBuildingInstance,
        timeOfDay: ResolvedTimeOfDay,
        front: Bool = false
    ) -> SKNode {
        let root = SKNode()
        root.name = "building_\(instance.id.uuidString)"
        let art = SKNode()
        root.addChild(art)

        if IsleMiniatureCache.shared.cachedStill(for: instance, time: timeOfDay) != nil,
           let ready = loadArt(instance, timeOfDay, front: front) {
            show(ready, in: art, instance: instance)
            playLoop(in: art, instance: instance, timeOfDay: timeOfDay, front: front)
        } else {
            art.alpha = 0
            Task { @MainActor [weak art] in
                let loaded = await Task.detached(priority: .userInitiated) { loadArt(instance, timeOfDay, front: front) }.value
                guard let art, let loaded else { return }
                show(loaded, in: art, instance: instance)
                start(.fadeIn(withDuration: 0.18), on: art)
                playLoop(in: art, instance: instance, timeOfDay: timeOfDay, front: front)
            }
        }
        guard !front else { return root }

        let model = IsleBlueprints.model(for: instance, time: timeOfDay)
        for outlet in model.smoke {
            addSmoke(to: root, at: project(outlet), dark: instance.isRuined)
        }
        if let beacon = model.beacon, timeOfDay.isLit, !instance.isRuined, !instance.isGiftBox {
            addBeacon(to: root, at: project(beacon), color: instance.definition.accentHex, strength: timeOfDay.windowGlowStrength)
        }
        return root
    }

    /// 在 Task 裡直接呼叫 `run` 會選到等動畫播完的 async 版本；重複動畫永遠播不完，所以從一般函式啟動。
    private static func start(_ action: SKAction, on node: SKNode) {
        node.run(action)
    }

    private static func loadArt(_ instance: IsleBuildingInstance, _ time: ResolvedTimeOfDay, front: Bool) -> Art? {
        // 完整圖一定要算：點擊遮罩與圖鑑縮圖都靠它
        guard let still = IsleMiniatureCache.shared.still(for: instance, time: time, front: front) else { return nil }
        if let layers = IsleMiniatureCache.shared.bobLayers(for: instance, time: time) {
            return .floating(base: layers.base, top: layers.floating, height: layers.height, seconds: layers.seconds)
        }
        return .still(still)
    }

    private static func fullFrameSprite(_ image: UIImage, _ instance: IsleBuildingInstance) -> SKSpriteNode {
        let frame = IsleMiniatureCache.frame(for: instance)
        let sprite = SKSpriteNode(
            texture: SKTexture(image: image),
            size: CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
        )
        // 錨點對到模型原點（基準格中心）
        sprite.anchorPoint = CGPoint(x: CGFloat(frame.left / frame.width), y: CGFloat(frame.below / frame.height))
        return sprite
    }

    private static func show(_ art: Art, in root: SKNode, instance: IsleBuildingInstance) {
        switch art {
        case .still(let image):
            root.addChild(fullFrameSprite(image, instance))
        case .floating(let base, let top, let height, let seconds):
            root.addChild(fullFrameSprite(base, instance))
            let sprite = fullFrameSprite(top, instance)
            sprite.zPosition = 0.1
            let up = SKAction.moveBy(x: 0, y: height, duration: seconds / 2)
            up.timingMode = .easeInEaseOut
            let down = SKAction.moveBy(x: 0, y: -height, duration: seconds / 2)
            down.timingMode = .easeInEaseOut
            sprite.run(.repeatForever(.sequence([up, down])))
            root.addChild(sprite)
        }
    }

    /// 會轉動的零件需要逐格繪製，算好後換掉靜態圖。
    private static func playLoop(in root: SKNode, instance: IsleBuildingInstance, timeOfDay: ResolvedTimeOfDay, front: Bool) {
        Task { @MainActor [weak root] in
            let loaded = await Task.detached(priority: .utility) {
                IsleMiniatureCache.shared.loop(for: instance, time: timeOfDay, front: front)
            }.value
            guard let root, let loop = loaded else { return }
            let frame = IsleMiniatureCache.frame(for: instance)
            let textures = loop.textures
            let sprite = SKSpriteNode(texture: textures[0], size: loop.rect.size)
            sprite.anchorPoint = CGPoint(
                x: (CGFloat(frame.left) - loop.rect.minX) / loop.rect.width,
                y: (loop.rect.maxY - CGFloat(frame.above)) / loop.rect.height
            )
            root.removeAllChildren()
            root.addChild(sprite)
            start(.repeatForever(.animate(with: textures, timePerFrame: loop.secondsPerFrame, resize: false, restore: false)), on: sprite)
        }
    }

    static func project(_ p: V3) -> CGPoint {
        CGPoint(
            x: CGFloat((p.x - p.z) * IsleMiniatureRenderer.tileHalfWidth),
            y: CGFloat(p.y * IsleMiniatureRenderer.heightScale - (p.x + p.z) * IsleMiniatureRenderer.tileHalfHeight)
        )
    }

    private static func addSmoke(to root: SKNode, at origin: CGPoint, dark: Bool) {
        let dot = SKTexture(image: Isle3DBuildingFactory.softDotImage)
        for i in 0..<3 {
            let puff = SKSpriteNode(texture: dot, size: CGSize(width: dark ? 11 : 7, height: dark ? 11 : 7))
            puff.name = Isle3DBuildingFactory.decorationName
            puff.position = origin
            puff.color = dark ? UIColor(white: 0.35, alpha: 1) : .white
            puff.colorBlendFactor = 1
            puff.alpha = 0
            puff.zPosition = 0.2
            let rise = SKAction.group([
                .moveBy(x: 5, y: 22, duration: 2.4),
                .scale(to: 2.0, duration: 2.4),
                .sequence([.fadeAlpha(to: dark ? 0.55 : 0.42, duration: 0.5), .fadeOut(withDuration: 1.9)]),
            ])
            let reset = SKAction.group([.move(to: origin, duration: 0), .scale(to: 1, duration: 0)])
            puff.run(.sequence([
                .wait(forDuration: Double(i) * 0.8),
                .repeatForever(.sequence([rise, reset])),
            ]))
            root.addChild(puff)
        }
    }

    private static func addBeacon(to root: SKNode, at origin: CGPoint, color hex: String, strength: CGFloat) {
        let paint = IslePaint(hex: hex)
        // 壓扁成等角視角的橢圓軌跡，光束繞塔一圈
        let squash = SKNode()
        squash.name = Isle3DBuildingFactory.decorationName
        squash.position = origin
        squash.yScale = 0.5
        squash.zPosition = 0.3
        let rig = SKNode()
        rig.name = Isle3DBuildingFactory.decorationName
        for side in [CGFloat(1), CGFloat(-1)] {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: side * 4, y: 3))
            path.addLine(to: CGPoint(x: side * 58, y: 15))
            path.addLine(to: CGPoint(x: side * 58, y: -15))
            path.addLine(to: CGPoint(x: side * 4, y: -3))
            path.closeSubpath()
            let beam = SKShapeNode(path: path)
            beam.name = Isle3DBuildingFactory.decorationName
            beam.fillColor = UIColor(red: CGFloat(paint.r), green: CGFloat(paint.g), blue: CGFloat(paint.b), alpha: 0.26 * strength)
            beam.strokeColor = .clear
            beam.blendMode = .add
            rig.addChild(beam)
        }
        rig.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 7)))
        squash.addChild(rig)
        root.addChild(squash)
    }
}
