import SpriteKit
import SwiftUI

public struct IsleScene25DView: UIViewRepresentable {
    public let stage: IsleStage
    public let onSelectBuilding: (UUID) -> Void
    public let onSelectTile: (IsleTile) -> Void

    public init(
        stage: IsleStage,
        onSelectBuilding: @escaping (UUID) -> Void,
        onSelectTile: @escaping (IsleTile) -> Void
    ) {
        self.stage = stage
        self.onSelectBuilding = onSelectBuilding
        self.onSelectTile = onSelectTile
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeUIView(context: Context) -> SKView {
        let view = SKView(frame: .zero)
        view.ignoresSiblingOrder = true
        view.preferredFramesPerSecond = 60

        let scene = ChronoIsle25DScene(size: CGSize(width: 400, height: 340))
        scene.scaleMode = .resizeFill
        scene.onSelectBuilding = { [weak coord = context.coordinator] id in coord?.parent.onSelectBuilding(id) }
        scene.onSelectTile = { [weak coord = context.coordinator] tile in coord?.parent.onSelectTile(tile) }
        view.presentScene(scene)
        context.coordinator.scene = scene

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(pinch)

        scene.configure(stage)
        return view
    }

    public func updateUIView(_ view: SKView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.scene?.configure(stage)
    }

    @MainActor
    public final class Coordinator: NSObject {
        var parent: IsleScene25DView
        weak var scene: ChronoIsle25DScene?

        init(parent: IsleScene25DView) {
            self.parent = parent
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let scene, let cam = scene.camera else { return }
            let delta = gesture.translation(in: gesture.view)
            gesture.setTranslation(.zero, in: gesture.view)
            let scale = cam.xScale
            scene.stopCameraMove()
            let area = scene.panArea
            cam.position.x = max(area.minX, min(area.maxX, cam.position.x - delta.x * scale))
            cam.position.y = max(area.minY, min(area.maxY, cam.position.y + delta.y * scale))
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let scene, let cam = scene.camera, gesture.state == .changed else { return }
            let factor = max(0.5, gesture.scale)
            gesture.scale = 1.0
            scene.stopCameraMove()
            let next = max(0.65, min(scene.widestScale, cam.xScale / factor))
            cam.setScale(next)
        }
    }
}

public final class ChronoIsle25DScene: SKScene {
    private static let tileW = CGFloat(IsleMiniatureRenderer.tileHalfWidth) * 2
    private static let tileH = CGFloat(IsleMiniatureRenderer.tileHalfHeight) * 2
    private let seaLayer = SKNode()
    private let islandLayer = SKNode()
    private let buildingLayer = SKNode()
    private let skyLayer = SKNode()
    private var tileShapes: [IsleTile: SKShapeNode] = [:]
    private var stage: IsleStage?
    private var lands: [IsleLand] = []
    private var shownFocus: IsleFocus?
    private var placedNodes: [UUID: (look: String, tile: IsleTile, node: SKNode)] = [:]
    private var lastTime: ResolvedTimeOfDay?
    private let camNode = SKCameraNode()

    var onSelectBuilding: ((UUID) -> Void)?
    var onSelectTile: ((IsleTile) -> Void)?

    public override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        // 場景可能在切換分頁時重新掛上；重複 addChild 會直接當掉
        guard camNode.parent == nil else { return }
        camera = camNode
        for node in [camNode, seaLayer, islandLayer, buildingLayer, skyLayer] { addChild(node) }
        aimCamera(animated: false)
    }

    /// 世界座標（單位：一格）投影到場景座標。
    static func project(x: Float, z: Float) -> CGPoint {
        CGPoint(x: CGFloat(x - z) * tileW / 2, y: -CGFloat(x + z) * tileH / 2)
    }

    static func isoPoint(_ tile: IsleTile) -> CGPoint {
        let spot = IsleGeometry.position(of: tile, pitch: IsleGeometry.seaPitch)
        return project(x: spot.x, z: spot.z)
    }

    static func isoPoint(_ plot: IslePlot) -> CGPoint {
        let spot = IsleGeometry.position(of: plot, pitch: IsleGeometry.seaPitch)
        return project(x: spot.x, z: spot.z)
    }

    /// 場景座標換回地塊；落在島外回傳 nil。
    static func tile(at point: CGPoint, lands: [IsleLand] = [.home]) -> IsleTile? {
        let a = Float(point.x / (tileW / 2)), b = Float(-point.y / (tileH / 2))
        return IsleGeometry.tile(atX: (a + b) / 2, z: (b - a) / 2, pitch: IsleGeometry.seaPitch, lands: lands)
    }

    /// 前排優先，而且要真的點在建築的像素上，後排露出來的部分才點得到。
    static func building(at point: CGPoint, in buildings: [IsleBuildingInstance], time: ResolvedTimeOfDay) -> UUID? {
        buildings
            .sorted { IsleGeometry.depth($0.tile) > IsleGeometry.depth($1.tile) }
            .first {
                let base = isoPoint($0.tile)
                return IsleMiniatureCache.shared.isSolid(
                    CGPoint(x: point.x - base.x, y: point.y - base.y), instance: $0, time: time
                )
            }?.id
    }

    public func configure(_ stage: IsleStage) {
        self.stage = stage
        if lastTime != stage.timeOfDay || lands != stage.lands {
            lastTime = stage.timeOfDay
            lands = stage.lands
            rebuildBase(timeOfDay: stage.timeOfDay)
            // 島變多了，全景的範圍也要跟著變
            if stage.focus == .all { shownFocus = nil }
        }
        let marks = stage.marks
        for (tile, shape) in tileShapes {
            if let kind = marks[tile] {
                mark(shape, kind.color, fill: 0.34, line: kind == .clear || kind == .crowded ? 1.8 : 2.4)
            } else {
                shape.isHidden = true
            }
        }
        syncBuildings(stage.buildings, timeOfDay: stage.timeOfDay)
        for (id, entry) in placedNodes { entry.node.alpha = stage.isFaded(id) ? 0.4 : 1 }
        if shownFocus != stage.focus { aimCamera(animated: shownFocus != nil) }
    }

    // MARK: - Camera

    /// 所有島中心點圍出的範圍。
    private var plotBounds: CGRect {
        let points = lands.map { Self.isoPoint($0.plot) }
        guard let first = points.first else { return .zero }
        return points.dropFirst().reduce(CGRect(origin: first, size: .zero)) {
            $0.union(CGRect(origin: $1, size: .zero))
        }
    }

    var panArea: CGRect { plotBounds.insetBy(dx: -140, dy: -110) }

    /// 剛好看得到整個群島的縮放倍率；單座島維持原本的取景。
    private var overviewScale: CGFloat {
        guard lands.count > 1 else { return 1.18 }
        let bounds = plotBounds.insetBy(dx: -300, dy: -175)
        return max(
            1.18,
            bounds.width / max(1, size.width),
            bounds.height / max(1, size.height)
        )
    }

    var widestScale: CGFloat { max(1.55, overviewScale * 1.1) }

    func stopCameraMove() { camNode.removeAction(forKey: "aim") }

    private func aimCamera(animated: Bool) {
        guard let stage else { return }
        shownFocus = stage.focus
        let center: CGPoint, scale: CGFloat
        switch stage.focus {
        case .plot(let plot):
            center = Self.isoPoint(plot)
            // 擴建的島比主島大一圈
            scale = plot == .home ? 1.18 : 1.4
        case .all:
            center = CGPoint(x: plotBounds.midX, y: plotBounds.midY)
            scale = overviewScale
        }
        let target = CGPoint(x: center.x, y: center.y + 8 - stage.lift * scale)
        // 雲影、海鷗與螢火蟲跟著目前看的地方
        skyLayer.position = center
        stopCameraMove()
        guard animated else {
            camNode.position = target
            camNode.setScale(scale)
            return
        }
        let move = SKAction.group([.move(to: target, duration: 0.55), .scale(to: scale, duration: 0.55)])
        move.timingMode = .easeInEaseOut
        camNode.run(move, withKey: "aim")
    }

    /// 畫面大小確定後重新取景，全景才會剛好塞滿。
    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if oldSize != size, stage?.focus == .all { aimCamera(animated: false) }
    }

    private func mark(_ shape: SKShapeNode, _ color: UIColor, fill: CGFloat, line: CGFloat) {
        shape.isHidden = false
        shape.fillColor = color.withAlphaComponent(fill)
        shape.strokeColor = color
        shape.lineWidth = line
    }

    private func syncBuildings(_ buildings: [IsleBuildingInstance], timeOfDay: ResolvedTimeOfDay) {
        let firstLoad = placedNodes.isEmpty
        let alive = Set(buildings.map(\.id))
        for (id, entry) in placedNodes where !alive.contains(id) {
            entry.node.removeFromParent()
            placedNodes[id] = nil
        }
        for item in buildings {
            let look = IsleMiniatureCache.artKey(for: item, time: timeOfDay)
            let spot = Self.isoPoint(item.tile)
            let z = CGFloat(IsleGeometry.depth(item.tile))
            let previous = placedNodes[item.id]
            if let old = previous, old.look == look {
                if old.tile != item.tile {
                    let rise = SKAction.move(to: CGPoint(x: spot.x, y: spot.y + 34), duration: 0.30)
                    rise.timingMode = .easeInEaseOut
                    let land = SKAction.move(to: spot, duration: 0.16)
                    land.timingMode = .easeIn
                    old.node.zPosition = z
                    // 固定 key：連續搬兩次時，後一次會取代前一次，不會停在半路
                    old.node.run(.sequence([rise, land]), withKey: "hop")
                    placedNodes[item.id] = (look, item.tile, old.node)
                }
                continue
            }
            previous?.node.removeFromParent()
            let node = Isle25DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
            node.position = spot
            node.zPosition = z
            buildingLayer.addChild(node)
            placedNodes[item.id] = (look, item.tile, node)
            let stem = { (key: String) in key.lastIndex(of: "|").map { String(key[..<$0]) } ?? key }
            if !firstLoad, previous.map({ stem($0.look) != stem(look) }) ?? true {
                node.setScale(0.2)
                let grow = SKAction.scale(to: 1.14, duration: 0.22)
                grow.timingMode = .easeOut
                node.run(.sequence([grow, .scale(to: 1, duration: 0.16)]))
            }
        }
    }

    // MARK: - Sea, island and ambience

    private func rebuildBase(timeOfDay: ResolvedTimeOfDay) {
        for layer in [seaLayer, islandLayer, skyLayer] { layer.removeAllChildren() }
        tileShapes.removeAll()
        seaLayer.zPosition = -1000
        skyLayer.zPosition = 2000

        switch timeOfDay {
        case .dawn: backgroundColor = UIColor(red: 0.36, green: 0.52, blue: 0.68, alpha: 1.0)
        case .day: backgroundColor = UIColor(red: 0.13, green: 0.52, blue: 0.72, alpha: 1.0)
        case .dusk: backgroundColor = UIColor(red: 0.30, green: 0.28, blue: 0.50, alpha: 1.0)
        case .night: backgroundColor = UIColor(red: 0.06, green: 0.13, blue: 0.26, alpha: 1.0)
        }
        addSea(timeOfDay)
        addIslands(timeOfDay)
        for bridge in IsleGeometry.bridges(between: lands, pitch: IsleGeometry.seaPitch) { addBridge(bridge, timeOfDay) }
        addSkyLife(timeOfDay)

        for tile in lands.flatMap(\.tiles) {
            let shape = makeIsoDiamond(width: Self.tileW - 3, height: Self.tileH - 1.5)
            shape.position = Self.isoPoint(tile)
            shape.zPosition = -20
            shape.isHidden = true
            islandLayer.addChild(shape)
            tileShapes[tile] = shape
        }
        addIslanders()
    }

    /// 這個點是不是落在某座島（含沙灘）上；`margin` 是離地塊多遠還算。
    private func isOverIsland(_ point: CGPoint, margin: Float = 0.8) -> Bool {
        let a = Float(point.x / (Self.tileW / 2)), b = Float(-point.y / (Self.tileH / 2))
        let x = (a + b) / 2, z = (b - a) / 2
        return lands.contains { land in
            let center = IsleGeometry.position(of: land.plot, pitch: IsleGeometry.seaPitch)
            return IsleCoast(land.shape).distance(x - center.x, z - center.z) < margin
        }
    }

    /// 海岸線外 `distance` 的等高線，給拍岸浪花用。
    private static func coastPath(_ shape: IsleShape, distance: Float) -> CGPath {
        let path = CGMutablePath()
        for (from, to) in IsleCoast(shape).contour(at: distance) {
            path.move(to: project(x: from.x, z: from.z))
            path.addLine(to: project(x: to.x, z: to.z))
        }
        return path
    }

    private func addBridge(_ bridge: IsleBridge, _ time: ResolvedTimeOfDay) {
        let frame = IsleMiniatureCache.bridgeFrame
        let sprite = SKSpriteNode()
        sprite.size = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
        sprite.anchorPoint = CGPoint(x: 0.5, y: CGFloat(frame.below / frame.height))
        sprite.position = Self.project(x: bridge.x, z: bridge.z)
        sprite.zPosition = -60
        guard let image = IsleMiniatureCache.shared.seaBridge(bridge, time: time) else { return }
        sprite.texture = SKTexture(image: image)
        islandLayer.addChild(sprite)
    }

    private func addSea(_ time: ResolvedTimeOfDay) {
        let dot = SKTexture(image: Isle3DBuildingFactory.softDotImage)
        // 中央較亮、外圍較深，海才有深淺
        for land in lands {
            let shoal = SKSpriteNode(texture: dot, size: CGSize(width: 760, height: 470))
            shoal.color = time == .night ? UIColor(red: 0.16, green: 0.36, blue: 0.56, alpha: 1)
                : time == .day ? UIColor(red: 0.30, green: 0.80, blue: 0.88, alpha: 1)
                : time == .dawn ? UIColor(red: 0.98, green: 0.74, blue: 0.68, alpha: 1)
                : UIColor(red: 0.96, green: 0.56, blue: 0.46, alpha: 1)
            shoal.colorBlendFactor = 1
            shoal.alpha = time == .day || time == .night ? 0.75 : 0.55
            shoal.zPosition = -5
            shoal.position = Self.isoPoint(land.plot)
            seaLayer.addChild(shoal)
        }

        // 粼粼波光
        let glint = time == .night ? UIColor(red: 0.62, green: 0.80, blue: 1, alpha: 1) : UIColor(white: 1, alpha: 1)
        let bounds = plotBounds.insetBy(dx: -320, dy: -560)
        for i in 0..<min(160, 60 * lands.count) {
            let x = bounds.minX + CGFloat(IsleScenery.noise(i, 11)) * bounds.width
            let y = bounds.minY + CGFloat(IsleScenery.noise(i, 12)) * bounds.height
            // 島的範圍內不畫，反正看不到
            if isOverIsland(CGPoint(x: x, y: y)) { continue }
            let w = 9 + CGFloat(IsleScenery.noise(i, 13)) * 15
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -w / 2, y: 0))
            path.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: -w / 4, y: 3))
            path.addQuadCurve(to: CGPoint(x: w / 2, y: 0), control: CGPoint(x: w / 4, y: 3))
            let wave = SKShapeNode(path: path)
            wave.strokeColor = glint
            wave.fillColor = .clear
            wave.lineWidth = 1.4
            wave.lineCap = .round
            wave.position = CGPoint(x: x, y: y)
            wave.alpha = 0.10
            wave.zPosition = 1
            let peak = 0.28 + CGFloat(IsleScenery.noise(i, 14)) * 0.25
            wave.run(.sequence([
                .wait(forDuration: Double(IsleScenery.noise(i, 15)) * 3),
                .repeatForever(.sequence([
                    .group([.fadeAlpha(to: peak, duration: 1.7), .moveBy(x: 5, y: -1.5, duration: 1.7)]),
                    .group([.fadeAlpha(to: 0.06, duration: 1.9), .moveBy(x: -5, y: 1.5, duration: 1.9)]),
                ])),
            ]))
            seaLayer.addChild(wave)
        }

        // 一圈圈拍上岸的浪花
        for (i, land) in lands.flatMap({ [(0, $0), (1, $0)] }) {
            let shore = Self.isoPoint(land.plot)
            let isHome = land.shape == .square
            let wide: CGFloat = isHome ? 1.12 : 1.05
            let foam = SKShapeNode(path: isHome ? shorePath(half: 3.42) : Self.coastPath(land.shape, distance: 0.9))
            foam.fillColor = .clear
            foam.strokeColor = UIColor.white.withAlphaComponent(time == .night ? 0.35 : 0.7)
            foam.lineWidth = 1.6
            foam.position = CGPoint(x: shore.x, y: shore.y - 18)
            foam.zPosition = 2
            foam.alpha = 0
            foam.setScale(wide)
            foam.run(.sequence([
                .wait(forDuration: Double(i) * 2.2),
                .repeatForever(.sequence([
                    .group([.scale(to: 1.0, duration: 3.2), .fadeAlpha(to: 0.9, duration: 2.2)]),
                    .fadeOut(withDuration: 0.9),
                    .scale(to: wide, duration: 0.3),
                ])),
            ]))
            seaLayer.addChild(foam)
        }

        let fleet: [(CGPoint, String, CGFloat, CGFloat)] = [
            (CGPoint(x: 150, y: -112), "#F87171", 0.95, 14), (CGPoint(x: -176, y: 116), "#FDE68A", 0.7, -12), (CGPoint(x: 196, y: 128), "#A5B4FC", 0.6, 10),
        ]
        // 擴建後，原本的航道可能變成陸地；只留在海上的船
        let boats = lands.flatMap { land -> [(CGPoint, String, CGFloat, CGFloat)] in
            let center = Self.isoPoint(land.plot)
            return fleet.map { (CGPoint(x: center.x + $0.0.x, y: center.y + $0.0.y), $0.1, $0.2, $0.3) }
        }.filter { lands.count == 1 || !isOverIsland($0.0, margin: 1.1) }.prefix(5)
        let frame = IsleMiniatureRenderer.Frame.building
        for (index, spec) in boats.enumerated() {
            guard let image = IsleMiniatureCache.shared.sailboat(sail: spec.1, time: time) else { continue }
            let boat = SKSpriteNode(texture: SKTexture(image: image), size: CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height)))
            boat.anchorPoint = CGPoint(x: 0.5, y: CGFloat(frame.below / frame.height))
            boat.position = spec.0
            boat.setScale(spec.2)
            boat.zPosition = 4
            let sail = SKAction.moveBy(x: spec.3, y: -spec.3 / 2, duration: 5 + Double(index))
            sail.timingMode = .easeInEaseOut
            let back = SKAction.moveBy(x: -spec.3, y: spec.3 / 2, duration: 5 + Double(index))
            back.timingMode = .easeInEaseOut
            boat.run(.repeatForever(.sequence([sail, back])))
            let lean = SKAction.rotate(toAngle: 0.05, duration: 1.4)
            lean.timingMode = .easeInEaseOut
            let leanBack = SKAction.rotate(toAngle: -0.05, duration: 1.4)
            leanBack.timingMode = .easeInEaseOut
            boat.run(.repeatForever(.sequence([lean, leanBack])))
            seaLayer.addChild(boat)
        }
    }

    private func addIslands(_ time: ResolvedTimeOfDay) {
        for land in lands {
            let frame = IsleMiniatureCache.islandFrame(land.shape)
            let island = SKSpriteNode()
            island.size = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
            island.anchorPoint = CGPoint(x: 0.5, y: CGFloat(frame.below / frame.height))
            island.position = Self.isoPoint(land.plot)
            island.zPosition = -100
            islandLayer.addChild(island)
            if let ready = IsleMiniatureCache.shared.cachedSeaIsland(land.shape, time: time) {
                island.texture = SKTexture(image: ready)
                continue
            }
            // 第一次要算零點幾秒，先放簡單底色，算好再淡入，不卡住畫面
            let placeholder = makePlaceholder(land, time)
            islandLayer.addChild(placeholder)
            island.alpha = 0
            let shape = land.shape
            Task { @MainActor [weak island, weak placeholder] in
                let image = await Task.detached(priority: .userInitiated) {
                    IsleMiniatureCache.shared.seaIsland(shape, time: time)
                }.value
                guard let island, let image else { return }
                Self.reveal(island, image: image, over: placeholder)
            }
        }
    }

    private func makePlaceholder(_ land: IsleLand, _ time: ResolvedTimeOfDay) -> SKNode {
        let dim: CGFloat = time == .night ? 0.42 : time == .day ? 1 : 0.8
        let path = CGMutablePath()
        for cell in land.shape.cells {
            let center = Self.project(x: Float(cell.x - 2), z: Float(cell.y - 2))
            path.addLines(between: [
                CGPoint(x: center.x, y: center.y + Self.tileH / 2), CGPoint(x: center.x + Self.tileW / 2, y: center.y),
                CGPoint(x: center.x, y: center.y - Self.tileH / 2), CGPoint(x: center.x - Self.tileW / 2, y: center.y),
            ])
            path.closeSubpath()
        }
        let node = SKNode()
        node.position = Self.isoPoint(land.plot)
        node.zPosition = -300
        let sand = SKShapeNode(path: path)
        let sandColor = UIColor(red: 0.91 * dim, green: 0.82 * dim, blue: 0.70 * dim, alpha: 1)
        sand.fillColor = sandColor
        sand.strokeColor = sandColor
        sand.lineWidth = 40
        sand.lineJoin = .round
        sand.position = CGPoint(x: 0, y: -16)
        let lawn = SKShapeNode(path: path)
        lawn.fillColor = UIColor(red: 0.42 * dim, green: 0.70 * dim, blue: 0.48 * dim, alpha: 1)
        lawn.strokeColor = .clear
        lawn.zPosition = 1
        node.addChild(sand)
        node.addChild(lawn)
        return node
    }

    /// 從一般函式啟動動畫，避免在 Task 裡選到 async 版本的 `run`。
    private static func reveal(_ island: SKSpriteNode, image: UIImage, over placeholder: SKNode?) {
        island.texture = SKTexture(image: image)
        island.run(.fadeIn(withDuration: 0.25))
        placeholder?.run(.sequence([.wait(forDuration: 0.3), .removeFromParent()]))
    }

    private func addSkyLife(_ time: ResolvedTimeOfDay) {
        let dot = SKTexture(image: Isle3DBuildingFactory.softDotImage)
        if time == .night {
            for i in 0..<12 {
                let fly = SKSpriteNode(texture: dot, size: CGSize(width: 6, height: 6))
                fly.color = UIColor(red: 1, green: 0.93, blue: 0.55, alpha: 1)
                fly.colorBlendFactor = 1
                fly.blendMode = .add
                fly.position = CGPoint(x: (CGFloat(IsleScenery.noise(i, 31)) - 0.5) * 280, y: (CGFloat(IsleScenery.noise(i, 32)) - 0.4) * 130)
                fly.alpha = 0
                let dx = (CGFloat(IsleScenery.noise(i, 33)) - 0.5) * 34, dy = 6 + CGFloat(IsleScenery.noise(i, 34)) * 14
                fly.run(.sequence([
                    .wait(forDuration: Double(IsleScenery.noise(i, 35)) * 4),
                    .repeatForever(.sequence([
                        .group([.fadeAlpha(to: 0.9, duration: 1.4), .moveBy(x: dx, y: dy, duration: 1.4)]),
                        .group([.fadeAlpha(to: 0.05, duration: 1.8), .moveBy(x: -dx, y: -dy, duration: 1.8)]),
                    ])),
                ]))
                skyLayer.addChild(fly)
            }
            return
        }
        // 雲影慢慢滑過島面
        for i in 0..<2 {
            let shade = SKSpriteNode(texture: dot, size: CGSize(width: 190, height: 84))
            shade.color = UIColor(red: 0.03, green: 0.10, blue: 0.22, alpha: 1)
            shade.colorBlendFactor = 1
            shade.alpha = 0.20
            shade.position = CGPoint(x: -360 - CGFloat(i) * 300, y: 70 - CGFloat(i) * 90)
            shade.run(.repeatForever(.sequence([
                .moveBy(x: 760, y: -60, duration: 34 + Double(i) * 6),
                .moveBy(x: -760, y: 60, duration: 0),
            ])))
            skyLayer.addChild(shade)
        }
        for i in 0..<3 {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -6, y: 2.5))
            path.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: -3, y: 4))
            path.addQuadCurve(to: CGPoint(x: 6, y: 2.5), control: CGPoint(x: 3, y: 4))
            let gull = SKShapeNode(path: path)
            gull.strokeColor = UIColor(white: 1, alpha: 0.92)
            gull.fillColor = .clear
            gull.lineWidth = 1.7
            gull.lineCap = .round
            gull.position = CGPoint(x: -150 + CGFloat(i) * 24, y: 142 + CGFloat(i % 2) * 14)
            gull.run(.repeatForever(.sequence([.scaleX(to: 1, y: 0.35, duration: 0.42), .scaleX(to: 1, y: 1, duration: 0.42)])))
            let out = SKAction.moveBy(x: 270, y: 16, duration: 15 + Double(i))
            out.timingMode = .easeInEaseOut
            let home = SKAction.moveBy(x: -270, y: -16, duration: 15 + Double(i))
            home.timingMode = .easeInEaseOut
            gull.run(.repeatForever(.sequence([out, home])))
            skyLayer.addChild(gull)
        }
    }

    /// 島民沿著主島草地外緣散步；後方兩邊走在建築後面，前方兩邊走在前面，不會穿牆。
    private func addIslanders() {
        let r: CGFloat = 2.62
        let back = CGPoint(x: 0, y: r * Self.tileH), right = CGPoint(x: r * Self.tileW, y: 0)
        let front = CGPoint(x: 0, y: -r * Self.tileH), left = CGPoint(x: -r * Self.tileW, y: 0)
        // 只比主島最後排更後面、最前排更前面一點，才不會蓋到隔壁島的房子
        let behind = CGFloat(IsleGeometry.depth(IsleTile(0, 0))) - 4, ahead = CGFloat(IsleGeometry.depth(IsleTile(4, 4))) + 4
        let route = [(back, behind), (right, ahead), (front, ahead), (left, behind)]
        let outfits: [UIColor] = [
            UIColor(red: 0.98, green: 0.75, blue: 0.25, alpha: 1),
            UIColor(red: 0.95, green: 0.50, blue: 0.62, alpha: 1),
            UIColor(red: 0.36, green: 0.66, blue: 0.94, alpha: 1),
        ]
        for (index, outfit) in outfits.enumerated() {
            let walker = SKNode()
            let shadow = SKShapeNode(ellipseOf: CGSize(width: 7, height: 3))
            shadow.fillColor = UIColor(white: 0, alpha: 0.25)
            shadow.strokeColor = .clear
            walker.addChild(shadow)
            let figure = SKNode()
            let body = SKShapeNode(rectOf: CGSize(width: 5, height: 6.5), cornerRadius: 2.2)
            body.fillColor = outfit
            body.strokeColor = .clear
            body.position = CGPoint(x: 0, y: 4)
            let head = SKShapeNode(circleOfRadius: 2.5)
            head.fillColor = UIColor(red: 0.99, green: 0.86, blue: 0.74, alpha: 1)
            head.strokeColor = .clear
            head.position = CGPoint(x: 0, y: 9)
            head.zPosition = 0.1
            figure.addChild(body)
            figure.addChild(head)
            figure.zPosition = 0.1
            figure.run(.repeatForever(.sequence([.moveBy(x: 0, y: 1.6, duration: 0.22), .moveBy(x: 0, y: -1.6, duration: 0.22)])))
            walker.addChild(figure)

            // 從不同角落出發
            walker.position = route[index].0
            walker.zPosition = route[index].1
            var steps: [SKAction] = []
            for leg in 1...4 {
                let from = route[(index + leg - 1) % 4], to = route[(index + leg) % 4]
                // 只有「右→前→左」兩段在前面
                let z = to.0 == front || from.0 == front ? ahead : behind
                steps.append(.run { [weak walker] in walker?.zPosition = z })
                steps.append(.move(to: to.0, duration: 15 + Double(index) * 2))
            }
            walker.run(.repeatForever(.sequence(steps)))
            islandLayer.addChild(walker)
        }
    }

    private func shorePath(half: Float) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<48 {
            let p = Isle25DBuildingFactory.project(IsleScenery.outline(Float(i) / 48 * 2 * .pi, half: half, power: 4.4))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }

    private func makeIsoDiamond(width: CGFloat, height: CGFloat) -> SKShapeNode {
        let hw = width * 0.5
        let hh = height * 0.5
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: hh))
        path.addLine(to: CGPoint(x: hw, y: 0))
        path.addLine(to: CGPoint(x: 0, y: -hh))
        path.addLine(to: CGPoint(x: -hw, y: 0))
        path.closeSubpath()
        return SKShapeNode(path: path)
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        handleTap(at: touch.location(in: self))
    }

    func handleTap(at point: CGPoint) {
        guard let stage else { return }
        // 擺放中只認地塊：建築已變淡，被高樓擋住的空地也要點得到
        if stage.carryingID == nil,
           let id = Self.building(at: point, in: stage.buildings, time: stage.timeOfDay) {
            onSelectBuilding?(id)
            return
        }
        guard let tile = Self.tile(at: point, lands: stage.lands) else { return }
        if stage.carryingID == nil, let standing = stage.buildings.first(where: { $0.tile == tile }) {
            onSelectBuilding?(standing.id)
        } else {
            onSelectTile?(tile)
        }
    }
}
