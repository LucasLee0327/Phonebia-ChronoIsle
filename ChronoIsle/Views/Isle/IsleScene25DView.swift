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
            let next = max(0.55, min(scene.widestScale, cam.xScale / factor))
            cam.setScale(next)
        }
    }
}

public final class ChronoIsle25DScene: SKScene {
    private static let tileW = CGFloat(IsleMiniatureRenderer.tileHalfWidth) * 2
    private static let tileH = CGFloat(IsleMiniatureRenderer.tileHalfHeight) * 2
    private static let levelRise = CGFloat(IsleGeometry.levelHeight * IsleMiniatureRenderer.heightScale)
    private let seaLayer = SKNode()
    private let islandLayer = SKNode()
    /// 建築、樹林、高台與島民都在同一層，前後順序才排得起來。
    private let worldLayer = SKNode()
    private let skyLayer = SKNode()
    private var tileShapes: [IsleTile: SKShapeNode] = [:]
    private var stage: IsleStage?
    private var lands: [IsleLand] = []
    private var ground = IsleGroundMap([])
    private var shownFocus: IsleFocus?
    private struct Placed {
        let look: String
        let item: IsleBuildingInstance
        let node: SKNode
        /// 直角形建築靠前的那一段。
        let front: SKNode?
    }
    private var placedNodes: [UUID: Placed] = [:]
    private var terrainNodes: [IsleTile: SKSpriteNode] = [:]
    private var pathDepth: [IsleTile: CGFloat] = [:]
    private var terrainDepth: [IsleTile: CGFloat] = [:]
    private var lastTime: ResolvedTimeOfDay?
    private var baseTask: Task<Void, Never>?
    private let camNode = SKCameraNode()

    var onSelectBuilding: ((UUID) -> Void)?
    var onSelectTile: ((IsleTile) -> Void)?

    public override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        // 場景可能在切換分頁時重新掛上；重複 addChild 會直接當掉
        guard camNode.parent == nil else { return }
        camera = camNode
        for node in [camNode, seaLayer, islandLayer, worldLayer, skyLayer] { addChild(node) }
        aimCamera(animated: false)
    }

    // MARK: - 座標

    /// 世界座標（單位：一格）投影到場景座標。
    static func project(x: Float, z: Float) -> CGPoint {
        CGPoint(x: CGFloat(x - z) * tileW / 2, y: -CGFloat(x + z) * tileH / 2)
    }

    static func isoPoint(_ tile: IsleTile, level: Int = 0) -> CGPoint {
        let spot = IsleGeometry.position(of: tile)
        let flat = project(x: spot.x, z: spot.z)
        return CGPoint(x: flat.x, y: flat.y + CGFloat(level) * levelRise)
    }

    static func isoPoint(_ plot: IslePlot) -> CGPoint {
        let spot = IsleGeometry.position(of: plot)
        return project(x: spot.x, z: spot.z)
    }

    private func spot(_ tile: IsleTile) -> CGPoint { Self.isoPoint(tile, level: ground.level(tile)) }

    /// 場景座標換回地塊；落在島外回傳 nil。高台畫得比較高，要先從最高的一層找起。
    static func tile(at point: CGPoint, ground: IsleGroundMap) -> IsleTile? {
        for level in [2, 1, 0] {
            let a = Float(point.x / (tileW / 2)), b = Float(-(point.y - CGFloat(level) * levelRise) / (tileH / 2))
            guard let tile = IsleGeometry.tile(atX: (a + b) / 2, z: (b - a) / 2) else { return nil }
            if let cell = ground.cell(tile), cell.level == level { return tile }
        }
        return nil
    }

    /// 前面的優先，而且要真的點在建築的像素上，後面露出來的部分才點得到。
    static func building(
        at point: CGPoint, in buildings: [IsleBuildingInstance], lands: [IsleLand], time: ResolvedTimeOfDay
    ) -> UUID? {
        let ground = IsleGroundMap(lands)
        let byID = Dictionary(buildings.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for piece in IsleDepthOrder.order(buildings: buildings, lands: lands).reversed() {
            guard case .building(let id, _) = piece, let item = byID[id] else { continue }
            let base = isoPoint(item.tile, level: ground.level(item.tile))
            let local = CGPoint(x: point.x - base.x, y: point.y - base.y)
            if IsleMiniatureCache.shared.isSolid(local, instance: item, time: time) { return id }
        }
        return nil
    }

    // MARK: - 更新

    public func configure(_ stage: IsleStage) {
        let before = self.stage
        self.stage = stage
        let landsChanged = lands != stage.lands
        if lastTime != stage.timeOfDay || landsChanged {
            lastTime = stage.timeOfDay
            lands = stage.lands
            ground = IsleGroundMap(lands)
            rebuildBase(timeOfDay: stage.timeOfDay)
            // 島變大了，全景的範圍也要跟著變
            if stage.focus == .all { shownFocus = nil }
        }
        syncBuildings(stage.buildings, timeOfDay: stage.timeOfDay)
        if landsChanged || before?.buildings != stage.buildings { arrangeDepth(stage) }
        let marks = stage.marks
        for (tile, shape) in tileShapes {
            guard let kind = marks[tile] else {
                shape.isHidden = true
                continue
            }
            shape.zPosition = terrainDepth[tile].map { $0 + 0.05 } ?? -20
            mark(shape, kind.color, fill: 0.34, line: kind == .clear || kind == .crowded ? 1.8 : 2.4)
        }
        for (id, entry) in placedNodes {
            entry.node.alpha = stage.isFaded(id) ? 0.4 : 1
            entry.front?.alpha = entry.node.alpha
        }
        if shownFocus != stage.focus { aimCamera(animated: shownFocus != nil) }
    }

    /// 由後往前給每個節點一個高度；擺設有變才重算。
    private func arrangeDepth(_ stage: IsleStage) {
        pathDepth.removeAll()
        terrainDepth.removeAll()
        for (index, piece) in IsleDepthOrder.order(buildings: stage.buildings, lands: lands).enumerated() {
            let z = CGFloat(index + 1)
            switch piece {
            case .terrain(let tile):
                terrainDepth[tile] = z
                terrainNodes[tile]?.zPosition = z
            case .path(let tile): pathDepth[tile] = z
            case .building(let id, let front):
                let entry = placedNodes[id]
                (front ? entry?.front : entry?.node)?.zPosition = z
            }
        }
    }

    // MARK: - Camera

    /// 所有板塊中心點圍出的範圍。
    private var plotBounds: CGRect {
        let points = lands.map { Self.isoPoint($0.plot) }
        guard let first = points.first else { return .zero }
        return points.dropFirst().reduce(CGRect(origin: first, size: .zero)) {
            $0.union(CGRect(origin: $1, size: .zero))
        }
    }

    var panArea: CGRect { plotBounds.insetBy(dx: -190, dy: -120) }

    /// 一塊板塊加上沙灘剛好放進畫面。
    private var plotScale: CGFloat { max(1.0, 560 / max(1, size.width), 340 / max(1, size.height)) }

    /// 剛好看得到整座島的縮放倍率。
    private var overviewScale: CGFloat {
        guard lands.count > 1 else { return plotScale }
        let bounds = plotBounds.insetBy(dx: -300, dy: -185)
        return max(plotScale, bounds.width / max(1, size.width), bounds.height / max(1, size.height))
    }

    var widestScale: CGFloat { max(1.7, overviewScale * 1.15) }

    func stopCameraMove() { camNode.removeAction(forKey: "aim") }

    private func aimCamera(animated: Bool) {
        guard let stage else { return }
        shownFocus = stage.focus
        let center: CGPoint, scale: CGFloat
        switch stage.focus {
        case .plot(let plot):
            center = Self.isoPoint(plot)
            scale = plotScale
        case .all:
            center = CGPoint(x: plotBounds.midX, y: plotBounds.midY)
            scale = overviewScale
        }
        let target = CGPoint(x: center.x, y: center.y + 12 - stage.lift * scale)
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

    /// 畫面大小確定後重新取景，才會剛好塞滿。
    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if oldSize != size { aimCamera(animated: false) }
    }

    private func mark(_ shape: SKShapeNode, _ color: UIColor, fill: CGFloat, line: CGFloat) {
        shape.isHidden = false
        shape.fillColor = color.withAlphaComponent(fill)
        shape.strokeColor = color
        shape.lineWidth = line
    }

    // MARK: - Buildings

    private func syncBuildings(_ buildings: [IsleBuildingInstance], timeOfDay: ResolvedTimeOfDay) {
        let firstLoad = placedNodes.isEmpty
        let alive = Set(buildings.map(\.id))
        for (id, entry) in placedNodes where !alive.contains(id) {
            entry.node.removeFromParent()
            entry.front?.removeFromParent()
            placedNodes[id] = nil
        }
        for item in buildings {
            let look = IsleMiniatureCache.imageKey(for: item, time: timeOfDay)
            let place = spot(item.tile)
            let previous = placedNodes[item.id]
            if let old = previous, old.look == look {
                if old.item.tile != item.tile {
                    for node in [old.node, old.front].compactMap({ $0 }) { hop(node, to: place) }
                    placedNodes[item.id] = Placed(look: look, item: item, node: old.node, front: old.front)
                }
                continue
            }
            previous?.node.removeFromParent()
            previous?.front?.removeFromParent()
            let node = Isle25DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
            let front = item.footprint == .corner
                ? Isle25DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay, front: true) : nil
            // 原地換圖（換時段、開箱）時沿用原本的前後位置
            node.zPosition = previous?.node.zPosition ?? 0
            front?.zPosition = previous?.front?.zPosition ?? 0
            for part in [node, front].compactMap({ $0 }) {
                part.position = place
                worldLayer.addChild(part)
            }
            placedNodes[item.id] = Placed(look: look, item: item, node: node, front: front)
            guard !firstLoad else { continue }
            if let previous, previous.item.turn != item.turn {
                for part in [node, front].compactMap({ $0 }) { swivel(part) }
            } else if previous.map({ Self.withoutTime($0.look) != Self.withoutTime(look) }) ?? true {
                for part in [node, front].compactMap({ $0 }) { popIn(part) }
            }
        }
    }

    static func withoutTime(_ look: String) -> Substring { look.lastIndex(of: "|").map { look[..<$0] } ?? look[...] }

    private func hop(_ node: SKNode, to place: CGPoint) {
        let rise = SKAction.move(to: CGPoint(x: place.x, y: place.y + 34), duration: 0.30)
        rise.timingMode = .easeInEaseOut
        let land = SKAction.move(to: place, duration: 0.16)
        land.timingMode = .easeIn
        // 固定 key：連續搬兩次時，後一次會取代前一次，不會停在半路
        node.run(.sequence([rise, land]), withKey: "hop")
    }

    private func popIn(_ node: SKNode) {
        node.setScale(0.2)
        let grow = SKAction.scale(to: 1.14, duration: 0.22)
        grow.timingMode = .easeOut
        node.run(.sequence([grow, .scale(to: 1, duration: 0.16)]))
    }

    /// 轉向：壓扁再彈開，像把模型轉過來。
    private func swivel(_ node: SKNode) {
        node.xScale = 0.55
        let open = SKAction.scaleX(to: 1.06, duration: 0.14)
        open.timingMode = .easeOut
        node.run(.sequence([open, .scaleX(to: 1, duration: 0.10)]))
    }

    // MARK: - Sea, island and ambience

    private func rebuildBase(timeOfDay: ResolvedTimeOfDay) {
        baseTask?.cancel()
        for layer in [seaLayer, islandLayer, skyLayer] { layer.removeAllChildren() }
        for node in terrainNodes.values { node.removeFromParent() }
        worldLayer.children.filter { $0.name == Self.walkerName }.forEach { $0.removeFromParent() }
        terrainNodes.removeAll()
        tileShapes.removeAll()
        seaLayer.zPosition = -3000
        islandLayer.zPosition = -2000
        skyLayer.zPosition = 9000

        switch timeOfDay {
        case .dawn: backgroundColor = UIColor(red: 0.36, green: 0.52, blue: 0.68, alpha: 1.0)
        case .day: backgroundColor = UIColor(red: 0.13, green: 0.52, blue: 0.72, alpha: 1.0)
        case .dusk: backgroundColor = UIColor(red: 0.30, green: 0.28, blue: 0.50, alpha: 1.0)
        case .night: backgroundColor = UIColor(red: 0.06, green: 0.13, blue: 0.26, alpha: 1.0)
        }
        addSea(timeOfDay)
        addIslands(timeOfDay)
        addSkyLife(timeOfDay)

        for tile in lands.flatMap(\.allTiles) {
            let shape = makeIsoDiamond(width: Self.tileW - 3, height: Self.tileH - 1.5)
            shape.position = spot(tile)
            shape.zPosition = -20
            shape.isHidden = true
            worldLayer.addChild(shape)
            tileShapes[tile] = shape
        }
        addIslanders()
    }

    /// 這個點是不是落在島（含沙灘）上；`margin` 是離地塊多遠還算。
    private func isOverIsland(_ point: CGPoint, margin: Float = 0.8) -> Bool {
        let a = Float(point.x / (Self.tileW / 2)), b = Float(-point.y / (Self.tileH / 2))
        let x = (a + b) / 2, z = (b - a) / 2
        return lands.contains { land in
            let center = IsleGeometry.position(of: land.plot)
            let dx = max(0, abs(x - center.x) - IsleTerrain.half), dz = max(0, abs(z - center.z) - IsleTerrain.half)
            return dx * dx + dz * dz < margin * margin
        }
    }

    private func addSea(_ time: ResolvedTimeOfDay) {
        let dot = SKTexture(image: Isle3DBuildingFactory.softDotImage)
        // 島的周圍較亮、外圍較深，海才有深淺
        for land in lands {
            let shoal = SKSpriteNode(texture: dot, size: CGSize(width: 980, height: 560))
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
        let bounds = plotBounds.insetBy(dx: -420, dy: -620)
        for i in 0..<min(170, 70 + 20 * lands.count) {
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

        // 一圈圈拍上岸的浪花：外圈先亮，再輪到內圈
        for land in lands {
            let terrain = IsleTerrain(land, in: ground, time: time)
            for (ring, level) in [Float(1.62), 1.34, 1.08].enumerated() {
                let path = CGMutablePath()
                for (from, to) in terrain.contour(at: level) {
                    path.move(to: Self.project(x: from.x, z: from.z))
                    path.addLine(to: Self.project(x: to.x, z: to.z))
                }
                guard !path.isEmpty else { continue }
                let foam = SKShapeNode(path: path)
                foam.fillColor = .clear
                foam.strokeColor = UIColor.white.withAlphaComponent(time == .night ? 0.35 : 0.75)
                foam.lineWidth = 1.2 + CGFloat(ring) * 0.3
                foam.lineCap = .round
                let shore = Self.isoPoint(land.plot)
                foam.position = CGPoint(x: shore.x, y: shore.y - 18)
                foam.zPosition = 2
                foam.alpha = 0
                foam.run(.sequence([
                    .wait(forDuration: Double(ring) * 0.9),
                    .repeatForever(.sequence([
                        .fadeAlpha(to: 0.35 + CGFloat(ring) * 0.25, duration: 0.9),
                        .fadeOut(withDuration: 1.5),
                        .wait(forDuration: 2.2),
                    ])),
                ]))
                seaLayer.addChild(foam)
            }
        }

        let fleet: [(Float, Float, String, CGFloat, CGFloat)] = [
            (5.9, 1.6, "#F87171", 0.95, 14), (-5.8, -1.9, "#FDE68A", 0.75, -12), (1.9, -6.0, "#A5B4FC", 0.65, 10), (-1.8, 6.1, "#6EE7B7", 0.85, 12),
        ]
        // 擴建後，原本的航道可能變成陸地；只留在海上的船
        let boats = lands.flatMap { land -> [(CGPoint, String, CGFloat, CGFloat)] in
            let center = IsleGeometry.position(of: land.plot)
            return fleet.map { (Self.project(x: center.x + $0.0, z: center.z + $0.1), $0.2, $0.3, $0.4) }
        }.filter { !isOverIsland($0.0, margin: 1.9) }.prefix(6)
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
        // 由後往前疊，前面的板塊才會蓋住後面板塊的邊
        let ordered = lands.sorted { ($0.plot.x + $0.plot.y, $0.plot.x) < ($1.plot.x + $1.plot.y, $1.plot.x) }
        var waiting: [(land: IsleLand, z: CGFloat, cover: SKNode)] = []
        for (index, land) in ordered.enumerated() {
            let z = CGFloat(index)
            if let ready = IsleMiniatureCache.shared.cachedPlate(land, in: lands, time: time) {
                show(ready, for: land, z: z, over: nil)
            } else {
                let cover = makePlaceholder(land, time)
                cover.zPosition = z - 500
                islandLayer.addChild(cover)
                waiting.append((land, z, cover))
            }
        }
        guard !waiting.isEmpty else { return }
        // 先畫正在看的那塊，其他的依序補上；先用簡單底色墊著，不卡住畫面
        let focus = stage?.focus
        waiting.sort { a, _ in focus == .plot(a.land.plot) }
        let all = lands
        baseTask = Task { @MainActor [weak self] in
            for entry in waiting {
                let land = entry.land
                let art = await Task.detached(priority: .userInitiated) {
                    IsleMiniatureCache.shared.plate(land, in: all, time: time)
                }.value
                guard let self, !Task.isCancelled else { return }
                if let art { self.show(art, for: land, z: entry.z, over: entry.cover) }
            }
        }
    }

    private func show(_ art: IsleMiniatureCache.PlateArt, for land: IsleLand, z: CGFloat, over cover: SKNode?) {
        func sprite(_ piece: IsleMiniatureCache.PlateArt.Piece, at origin: CGPoint) -> SKSpriteNode {
            let node = SKSpriteNode(texture: SKTexture(image: piece.image), size: piece.rect.size)
            node.position = CGPoint(x: origin.x + piece.rect.midX, y: origin.y - piece.rect.midY)
            return node
        }
        let base = sprite(art.ground, at: Self.isoPoint(land.plot))
        base.zPosition = z
        islandLayer.addChild(base)
        var fresh = [base]
        for (local, piece) in art.pieces {
            let tile = land.plot.tile(local.x, local.y)
            let node = sprite(piece, at: Self.isoPoint(tile))
            node.zPosition = terrainDepth[tile] ?? 0
            worldLayer.addChild(node)
            terrainNodes[tile] = node
            fresh.append(node)
        }
        guard let cover else { return }
        for node in fresh {
            node.alpha = 0
            node.run(.fadeIn(withDuration: 0.25))
        }
        cover.run(.sequence([.wait(forDuration: 0.3), .removeFromParent()]))
    }

    private func makePlaceholder(_ land: IsleLand, _ time: ResolvedTimeOfDay) -> SKNode {
        let dim: CGFloat = time == .night ? 0.42 : time == .day ? 1 : 0.8
        let half = IsleTerrain.half, path = CGMutablePath()
        path.addLines(between: [
            Self.project(x: -half, z: -half), Self.project(x: half, z: -half), Self.project(x: half, z: half), Self.project(x: -half, z: half),
        ])
        path.closeSubpath()
        let node = SKNode()
        node.position = Self.isoPoint(land.plot)
        let sand = SKShapeNode(path: path)
        let sandColor = UIColor(red: 0.91 * dim, green: 0.82 * dim, blue: 0.70 * dim, alpha: 1)
        sand.fillColor = sandColor
        sand.strokeColor = sandColor
        sand.lineWidth = 40
        sand.lineJoin = .round
        sand.position = CGPoint(x: 0, y: -16)
        sand.zPosition = -0.5
        let lawn = SKShapeNode(path: path)
        let grass = IsleBiomeColors(land.plate.biome).grass
        lawn.fillColor = UIColor(red: CGFloat(grass.r) * dim * 0.95, green: CGFloat(grass.g) * dim * 0.95, blue: CGFloat(grass.b) * dim * 0.95, alpha: 1)
        lawn.strokeColor = lawn.fillColor
        node.addChild(sand)
        node.addChild(lawn)
        return node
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

    // MARK: - 島民

    private static let walkerName = "islander"

    /// 島民能站的地方：一格路，或路盡頭那座棧橋的末端。
    private enum Stop: Equatable {
        case road(IsleTile)
        case pier(IsleTile, IsleTile)

        var tile: IsleTile {
            switch self {
            case .road(let tile), .pier(let tile, _): return tile
            }
        }
    }

    private func stops(from stop: Stop) -> [Stop] {
        guard case .road(let tile) = stop else { return [.road(stop.tile)] }
        guard let here = ground.cell(tile) else { return [] }
        return tile.neighbors.compactMap { next -> Stop? in
            guard let there = ground.cell(next) else {
                // 棧橋只蓋在每邊正中間、地面那一層的路
                let isMiddle = tile.localX == 2 || tile.localY == 2
                return isMiddle && here.level == 0 && here.ground != .bridge ? .pier(tile, next - tile) : nil
            }
            let climbs = abs(there.level - here.level) == 1 && (here.ground == .stairs || there.ground == .stairs)
            return there.ground.isPath && there.ground != .fountain && (there.level == here.level || climbs) ? .road(next) : nil
        }
    }

    private func place(of stop: Stop) -> CGPoint {
        switch stop {
        case .road(let tile):
            let base = spot(tile)
            let rise: CGFloat
            switch ground.cell(tile)?.ground {
            case .stairs?: rise = Self.levelRise * 0.45
            case .bridge?: rise = 4.5
            default: rise = 0
            }
            return CGPoint(x: base.x, y: base.y + rise)
        case .pier(let tile, let side):
            let p = IsleGeometry.position(of: tile)
            let end = Self.project(x: p.x + Float(side.x) * 1.8, z: p.z + Float(side.y) * 1.8)
            return CGPoint(x: end.x, y: end.y - 9)
        }
    }

    /// 島民沿著路散步、過橋、爬石階，走到棧橋盡頭看看海再回頭。
    private func addIslanders() {
        let roads = lands.flatMap(\.allTiles).filter { stops(from: .road($0)).isEmpty == false && ground.cell($0)?.ground == .road }
        guard !roads.isEmpty else { return }
        let outfits: [UIColor] = [
            UIColor(red: 0.98, green: 0.75, blue: 0.25, alpha: 1),
            UIColor(red: 0.95, green: 0.50, blue: 0.62, alpha: 1),
            UIColor(red: 0.36, green: 0.66, blue: 0.94, alpha: 1),
            UIColor(red: 0.45, green: 0.80, blue: 0.58, alpha: 1),
            UIColor(red: 0.72, green: 0.58, blue: 0.95, alpha: 1),
        ]
        let count = min(14, 2 + lands.count * 2)
        for index in 0..<count {
            let walker = SKNode()
            walker.name = Self.walkerName
            let shadow = SKShapeNode(ellipseOf: CGSize(width: 7, height: 3))
            shadow.fillColor = UIColor(white: 0, alpha: 0.25)
            shadow.strokeColor = .clear
            walker.addChild(shadow)
            let figure = SKNode()
            let body = SKShapeNode(rectOf: CGSize(width: 5, height: 6.5), cornerRadius: 2.2)
            body.fillColor = outfits[index % outfits.count]
            body.strokeColor = .clear
            body.position = CGPoint(x: 0, y: 4)
            let head = SKShapeNode(circleOfRadius: 2.5)
            head.fillColor = UIColor(red: 0.99, green: 0.86, blue: 0.74, alpha: 1)
            head.strokeColor = .clear
            head.position = CGPoint(x: 0, y: 9)
            head.zPosition = 0.02
            figure.addChild(body)
            figure.addChild(head)
            figure.zPosition = 0.02
            figure.run(.repeatForever(.sequence([.moveBy(x: 0, y: 1.6, duration: 0.22), .moveBy(x: 0, y: -1.6, duration: 0.22)])))
            walker.addChild(figure)
            let start = Stop.road(roads[index * roads.count / count])
            walker.position = place(of: start)
            worldLayer.addChild(walker)
            stroll(walker, at: start, from: nil)
        }
    }

    private func stroll(_ walker: SKNode, at stop: Stop, from last: Stop?) {
        let options = stops(from: stop)
        // 不馬上折返，除非已經走到底
        let onward = options.filter { $0 != last }
        guard let next = (onward.isEmpty ? options : onward).randomElement() else { return }
        // 跨格時站在比較前面的那格上，才不會被自己腳下的路蓋住
        walker.zPosition = max(pathDepth[stop.tile] ?? 0, pathDepth[next.tile] ?? 0) + 0.4
        let goal = place(of: next)
        let distance = hypot(goal.x - walker.position.x, goal.y - walker.position.y)
        var steps: [SKAction] = [.move(to: goal, duration: Double(distance) / 15)]
        if case .pier = next { steps.append(.wait(forDuration: Double.random(in: 2...5))) }
        steps.append(.run { [weak self, weak walker] in
            guard let self, let walker, walker.parent != nil else { return }
            self.stroll(walker, at: next, from: stop)
        })
        walker.run(.sequence(steps))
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
           let id = Self.building(at: point, in: stage.buildings, lands: stage.lands, time: stage.timeOfDay) {
            onSelectBuilding?(id)
            return
        }
        guard let tile = Self.tile(at: point, ground: ground) else { return }
        if stage.carryingID == nil, let standing = stage.buildings.first(where: { $0.cells.contains(tile) }) {
            onSelectBuilding?(standing.id)
        } else if ground.isBuildable(tile) {
            onSelectTile?(tile)
        }
    }
}
