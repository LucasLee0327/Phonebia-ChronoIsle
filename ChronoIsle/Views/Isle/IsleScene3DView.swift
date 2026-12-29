import SceneKit
import SwiftUI

public struct IsleScene3DView: UIViewRepresentable {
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

    public func makeUIView(context: Context) -> SCNView {
        let view = IsleSceneKitView(frame: .zero)
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.isPlaying = true
        view.preferredFramesPerSecond = 60

        let scene = SCNScene()
        view.scene = scene
        context.coordinator.scene = scene

        // Strict top-down elevated orbit camera
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 36
        cameraNode.camera?.zNear = 0.5
        cameraNode.camera?.zFar = 200
        scene.rootNode.addChildNode(cameraNode)
        context.coordinator.cameraNode = cameraNode
        context.coordinator.aimCamera(at: stage)
        view.onResize = { [weak coordinator = context.coordinator] size in coordinator?.resize(to: size) }

        // Lighting nodes
        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1100
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowSampleCount = 8
        sun.light?.shadowRadius = 4
        sun.light?.shadowMapSize = CGSize(width: 2048, height: 2048)
        sun.light?.shadowColor = UIColor(red: 0.04, green: 0.08, blue: 0.20, alpha: 0.42)
        sun.eulerAngles = SCNVector3(-Float.pi * 0.34, Float.pi * 0.25, 0)
        scene.rootNode.addChildNode(sun)
        context.coordinator.sunNode = sun

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 420
        scene.rootNode.addChildNode(ambient)
        context.coordinator.ambientNode = ambient

        // Floating Sky Island base (5×5 tiles + tapered rock underside + waterfall + satellite rocks)
        let islandRoot = SCNNode()
        islandRoot.name = "island_root"
        scene.rootNode.addChildNode(islandRoot)
        context.coordinator.islandRoot = islandRoot

        let buildingsRoot = SCNNode()
        buildingsRoot.name = "buildings_root"
        islandRoot.addChildNode(buildingsRoot)
        context.coordinator.buildingsRoot = buildingsRoot

        context.coordinator.buildIslandGeometry(lands: stage.lands, timeOfDay: stage.timeOfDay)
        context.coordinator.applyLighting(timeOfDay: stage.timeOfDay, scene: scene)
        context.coordinator.syncBuildings(stage)

        // Gestures
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        view.addGestureRecognizer(tap)
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(pinch)

        return view
    }

    public func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.parent = self
        guard let scene = view.scene else { return }
        let coordinator = context.coordinator
        if coordinator.lastTimeOfDay != stage.timeOfDay {
            coordinator.applyLighting(timeOfDay: stage.timeOfDay, scene: scene)
            if coordinator.lands == stage.lands { coordinator.retimeIsland(timeOfDay: stage.timeOfDay) }
        }
        if coordinator.lands != stage.lands {
            coordinator.buildIslandGeometry(lands: stage.lands, timeOfDay: stage.timeOfDay)
            if stage.focus == .all { coordinator.shownFocus = nil }
        }
        if coordinator.shownFocus != stage.focus { coordinator.aimCamera(at: stage) }
        // 建築多的時候降到 30 格，省電也不發燙
        view.preferredFramesPerSecond = stage.buildings.count > 60 ? 30 : 60
        context.coordinator.syncBuildings(stage)
    }

    @MainActor
    public final class Coordinator: NSObject {
        var parent: IsleScene3DView
        weak var scene: SCNScene?
        var cameraNode: SCNNode?
        var sunNode: SCNNode?
        var ambientNode: SCNNode?
        var islandRoot: SCNNode?
        var buildingsRoot: SCNNode?

        var azimuthDeg: Float = IsleCameraMath.defaultAzimuthDegrees
        var elevationDeg: Float = IsleCameraMath.defaultElevationDegrees
        var distance: Float = IsleCameraMath.defaultDistance

        var lastTimeOfDay: ResolvedTimeOfDay?
        private(set) var lands: [IsleLand] = []
        var shownFocus: IsleFocus?
        /// 鏡頭看著的點（y 固定）。
        private var target: (x: Float, z: Float) = (0, 0)
        private var aspect: Float = 1.1
        private var viewSize = CGSize(width: 390, height: 340)
        private var farthest: Float = IsleCameraMath.maxDistance
        private var tileNodes: [IsleTile: SCNNode] = [:]
        private var sceneryRoot = SCNNode()
        private var placedNodes: [UUID: (look: String, tile: IsleTile, node: SCNNode)] = [:]

        init(parent: IsleScene3DView) {
            self.parent = parent
        }

        func applyCameraTransform() {
            guard let cameraNode else { return }
            elevationDeg = IsleCameraMath.clampedElevationDegrees(elevationDeg)
            distance = IsleCameraMath.clampedDistance(distance, limit: farthest)
            let p = IsleCameraMath.orbitPosition(
                azimuthDegrees: azimuthDeg,
                elevationDegrees: elevationDeg,
                distance: distance,
                targetY: -0.15,
                limit: farthest
            )
            // 鏡頭沿著自己的下方平移，島就會在畫面上往上移，角度不變
            let halfView = distance * tan(18 * Float.pi / 180)
            let drop = Float(parent.stage.lift / max(1, viewSize.height)) * 2 * halfView
            let elevation = elevationDeg * .pi / 180, azimuth = azimuthDeg * .pi / 180
            cameraNode.position = SCNVector3(
                target.x + p.x + drop * sin(elevation) * sin(azimuth),
                p.y - drop * cos(elevation),
                target.z + p.z + drop * sin(elevation) * cos(azimuth)
            )
            // 朝向直接由角度算出，轉場動畫中途也不會歪掉
            cameraNode.eulerAngles = SCNVector3(-elevationDeg * .pi / 180, azimuthDeg * .pi / 180, 0)
        }

        /// 把鏡頭移到選定的島或群島全景；第一次直接就位，之後平滑移動。
        func aimCamera(at stage: IsleStage, animated: Bool? = nil) {
            let animated = animated ?? (shownFocus != nil)
            shownFocus = stage.focus
            let framing = IsleGeometry.framing(stage.focus, plots: stage.lands.map(\.plot), pitch: IsleGeometry.skyPitch)
            let overview = IsleGeometry.framing(.all, plots: stage.lands.map(\.plot), pitch: IsleGeometry.skyPitch)
            target = (framing.x, framing.z)
            distance = IsleCameraMath.fittingDistance(reach: framing.reach, aspect: aspect)
            farthest = max(IsleCameraMath.maxDistance, IsleCameraMath.fittingDistance(reach: overview.reach, aspect: aspect) * 1.15)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.55 : 0
            applyCameraTransform()
            SCNTransaction.commit()
        }

        /// 畫面大小確定後重新取景；直式的擺設畫面比首頁窄，鏡頭要退遠一點才放得下。
        func resize(to size: CGSize) {
            guard size.width > 0, size.height > 0 else { return }
            viewSize = size
            if let lastTimeOfDay { scene?.background.contents = IsleSkyPainter.backdrop(for: lastTimeOfDay, filling: size) }
            let next = Float(size.width / size.height)
            guard abs(next - aspect) > 0.03 else { return }
            aspect = next
            aimCamera(at: parent.stage, animated: false)
        }

        func applyLighting(timeOfDay: ResolvedTimeOfDay, scene: SCNScene) {
            lastTimeOfDay = timeOfDay
            let sky = IsleSkyPainter.palette(for: timeOfDay)
            scene.background.contents = IsleSkyPainter.backdrop(for: timeOfDay, filling: viewSize)
            scene.lightingEnvironment.contents = IsleSkyPainter.environment(for: timeOfDay)
            scene.lightingEnvironment.intensity = sky.environmentIntensity
            sunNode?.light?.color = sky.sun
            sunNode?.light?.intensity = sky.sunIntensity
            ambientNode?.light?.color = sky.ambient
            ambientNode?.light?.intensity = sky.ambientIntensity
        }

        func buildIslandGeometry(lands: [IsleLand], timeOfDay: ResolvedTimeOfDay) {
            guard let islandRoot else { return }
            self.lands = lands
            for node in tileNodes.values { node.removeFromParentNode() }
            tileNodes.removeAll()

            // Distinct bevelled grass tiles for every island (no overlap, hardware Z-buffer!)
            for tile in lands.flatMap(\.tiles) {
                let tileGeo = SCNBox(width: 0.96, height: 0.18, length: 0.96, chamferRadius: 0.03)
                let mat = SCNMaterial()
                mat.roughness.contents = 0.85
                mat.lightingModel = .physicallyBased
                tileGeo.materials = [mat]

                let tileNode = SCNNode(geometry: tileGeo)
                tileNode.name = "tile_\(tile.x)_\(tile.y)"
                tileNode.position = Self.spot(tile, y: -0.09)
                islandRoot.addChildNode(tileNode)
                tileNodes[tile] = tileNode
            }

            rebuildScenery(timeOfDay: timeOfDay)
            updateIslandColors(timeOfDay: timeOfDay)
        }

        private static func spot(_ tile: IsleTile, y: Float) -> SCNVector3 {
            let p = IsleGeometry.position(of: tile, pitch: IsleGeometry.skyPitch)
            return SCNVector3(p.x, y, p.z)
        }

        /// 島體、瀑布、衛星小島與雲；燈光會隨時段亮起，所以換時段時重建。
        private func rebuildScenery(timeOfDay: ResolvedTimeOfDay) {
            sceneryRoot.removeFromParentNode()
            sceneryRoot = SCNNode()
            sceneryRoot.name = "scenery"
            islandRoot?.addChildNode(sceneryRoot)
            for land in lands {
                let center = IsleGeometry.position(of: land.plot, pitch: IsleGeometry.skyPitch)
                let ground = SCNNode()
                ground.position = SCNVector3(center.x, 0, center.z)
                sceneryRoot.addChildNode(ground)
                addScenery(around: land, to: ground, timeOfDay: timeOfDay)
            }
            for bridge in IsleGeometry.bridges(between: lands, pitch: IsleGeometry.skyPitch) {
                let node = Isle3DBuildingFactory.meshNode(
                    IsleScenery.bridge(length: bridge.length, alongX: bridge.alongX, footing: 0, time: timeOfDay).fixed,
                    cacheKey: "scenery|\(timeOfDay.rawValue)|bridge\(bridge.alongX)|\(bridge.length)"
                )
                node.position = SCNVector3(bridge.x, 0, bridge.z)
                sceneryRoot.addChildNode(node)
            }
        }

        /// 一座島的地形與周邊小景。衛星小島與雲只放在沒有鄰島的那一側，才不會卡進別座島。
        private func addScenery(around land: IsleLand, to ground: SCNNode, timeOfDay: ResolvedTimeOfDay) {
            let plot = land.plot, isHome = land.shape == .square
            let owned = Set(lands.map(\.plot))
            func isOpen(_ dx: Int, _ dy: Int) -> Bool { !owned.contains(IslePlot(plot.x + dx, plot.y + dy)) }
            let key = "scenery|\(timeOfDay.rawValue)"

            ground.addChildNode(Isle3DBuildingFactory.meshNode(
                IsleScenery.skyIsland(shape: land.shape, time: timeOfDay).fixed, cacheKey: key + "|island|\(land.shape.rawValue)"
            ))
            if isHome {
                // 泉眼與瀑布是主島的招牌
                let falls = Isle3DBuildingFactory.meshNode(IsleScenery.waterfall().fixed, cacheKey: "scenery|falls")
                falls.name = Isle3DBuildingFactory.decorationName
                ground.addChildNode(falls)
                addWaterfallSpray(to: ground)
            }

            // 主島旁三座緩緩浮沉的衛星小島
            let islets: [(Float, Float, Float, Float, Bool)] = [
                (-3.95, -0.35, 1.0, 1.15, isOpen(-1, 0)), (3.35, -0.75, -2.6, 1.15, isOpen(1, 0)), (-1.6, -1.95, 3.0, 0.95, isOpen(0, 1)),
            ]
            for (kind, spec) in islets.enumerated() where isHome && spec.4 {
                let node = Isle3DBuildingFactory.meshNode(
                    IsleScenery.islet(kind, time: timeOfDay).fixed, cacheKey: key + "|islet\(kind)"
                )
                node.position = SCNVector3(spec.0, spec.1, spec.2)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                float(node, height: 0.18, seconds: 1.9 + Double(kind) * 0.4)
                ground.addChildNode(node)
            }

            let clouds: [(Float, Float, Float, Float, Bool)] = [
                (-3.3, -1.7, -3.2, 1.5, isOpen(-1, 0) && isOpen(0, -1) && isOpen(-1, -1)), (3.9, -1.9, 1.7, 1.2, isOpen(1, 0)),
                (0.6, -2.6, 3.7, 1.35, isOpen(0, 1)), (-4.6, 0.6, -2.4, 0.9, isOpen(-1, 0)),
            ]
            for (index, spec) in clouds.enumerated() where spec.4 {
                let node = Isle3DBuildingFactory.meshNode(IsleScenery.cloud(seed: index).fixed, cacheKey: "scenery|cloud\(index)")
                node.name = Isle3DBuildingFactory.decorationName
                // 擴建的島比主島寬，雲要再往外推
                let spread: Float = isHome ? 1 : 1.3
                node.position = SCNVector3(spec.0 * spread, spec.1, spec.2 * spread)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                node.castsShadow = false
                let drift = SCNAction.moveBy(x: 0.7, y: 0.05, z: -0.35, duration: 11 + Double(index) * 2.5)
                drift.timingMode = .easeInEaseOut
                node.runAction(.repeatForever(.sequence([drift, drift.reversed()])))
                ground.addChildNode(node)
            }

            if timeOfDay == .night { ground.addChildNode(fireflies()) }
        }

        private func addWaterfallSpray(to ground: SCNNode) {
            // 順著水幕落下的水花，讓瀑布真的在流動
            let drops = SCNParticleSystem()
            drops.particleImage = Isle3DBuildingFactory.softDotImage
            drops.birthRate = 34
            drops.particleLifeSpan = 1.15
            drops.particleSize = 0.045
            drops.particleSizeVariation = 0.03
            drops.particleVelocity = 0.7
            drops.particleVelocityVariation = 0.25
            drops.emittingDirection = SCNVector3(0.05, -1, 0)
            drops.acceleration = SCNVector3(0, -2.6, 0)
            drops.spreadingAngle = 3
            drops.emitterShape = SCNBox(width: 0.04, height: 0.02, length: 0.30, chamferRadius: 0)
            drops.particleColor = UIColor(white: 1, alpha: 0.75)
            drops.blendMode = .alpha
            let dropNode = SCNNode()
            dropNode.position = SCNVector3(3.15, -0.12, 0.15)
            dropNode.addParticleSystem(drops)
            ground.addChildNode(dropNode)

            let mist = SCNParticleSystem()
            mist.particleImage = Isle3DBuildingFactory.softDotImage
            mist.birthRate = 8
            mist.particleLifeSpan = 1.8
            mist.particleSize = 0.24
            mist.particleSizeVariation = 0.1
            mist.particleVelocity = 0.3
            mist.spreadingAngle = 60
            mist.particleColor = UIColor(red: 0.90, green: 0.96, blue: 1.0, alpha: 0.30)
            mist.blendMode = .alpha
            let mistNode = SCNNode()
            mistNode.position = SCNVector3(3.20, -2.50, 0.15)
            mistNode.addParticleSystem(mist)
            ground.addChildNode(mistNode)
        }

        private func float(_ node: SCNNode, height: CGFloat, seconds: Double) {
            let up = SCNAction.moveBy(x: 0, y: height, z: 0, duration: seconds)
            up.timingMode = .easeInEaseOut
            node.runAction(.repeatForever(.sequence([up, up.reversed()])))
        }

        private func fireflies() -> SCNNode {
            let glow = SCNParticleSystem()
            glow.particleImage = Isle3DBuildingFactory.softDotImage
            glow.birthRate = 5
            glow.particleLifeSpan = 4.5
            glow.particleSize = 0.04
            glow.particleSizeVariation = 0.02
            glow.particleVelocity = 0.12
            glow.particleVelocityVariation = 0.1
            glow.spreadingAngle = 180
            glow.emitterShape = SCNBox(width: 5.2, height: 0.5, length: 5.2, chamferRadius: 0)
            glow.particleColor = UIColor(red: 1.0, green: 0.92, blue: 0.55, alpha: 0.9)
            glow.blendMode = .additive
            let node = SCNNode()
            node.position = SCNVector3(0, 0.55, 0)
            node.addParticleSystem(glow)
            return node
        }

        func retimeIsland(timeOfDay: ResolvedTimeOfDay) {
            rebuildScenery(timeOfDay: timeOfDay)
            updateIslandColors(timeOfDay: timeOfDay)
        }

        private func updateIslandColors(timeOfDay: ResolvedTimeOfDay) {
            // 底色固定，明暗交給燈光；夜裡稍微提藍，棋盤才不會糊成一片
            let night = timeOfDay == .night
            let grassA = night ? UIColor(red: 0.50, green: 0.80, blue: 0.62, alpha: 1) : UIColor(red: 0.50, green: 0.79, blue: 0.50, alpha: 1)
            let grassB = night ? UIColor(red: 0.42, green: 0.71, blue: 0.56, alpha: 1) : UIColor(red: 0.42, green: 0.72, blue: 0.45, alpha: 1)

            for (tile, node) in tileNodes {
                node.geometry?.firstMaterial?.diffuse.contents = (tile.localX + tile.localY) % 2 == 0 ? grassA : grassB
            }
        }

        func syncBuildings(_ stage: IsleStage) {
            let buildings = stage.buildings, timeOfDay = stage.timeOfDay
            // Highlight selected tile or valid move targets
            let marks = stage.marks
            for (tile, node) in tileNodes {
                let color = marks[tile].map { kind in
                    kind.color.withAlphaComponent(kind == .clear || kind == .crowded ? 0.36 : 0.45)
                }
                node.geometry?.firstMaterial?.emission.contents = color ?? UIColor.black
            }

            guard let buildingsRoot else { return }
            // 只更新有變動的建築：其他建築的動畫不會因為蓋了一棟新的就全部重來
            let firstLoad = placedNodes.isEmpty
            let alive = Set(buildings.map(\.id))
            for (id, entry) in placedNodes where !alive.contains(id) {
                entry.node.removeFromParentNode()
                placedNodes[id] = nil
            }
            for item in buildings {
                let look = IsleMiniatureCache.artKey(for: item, time: timeOfDay)
                let spot = Self.spot(item.tile, y: 0.005)
                if let old = placedNodes[item.id], old.look == look {
                    if old.tile != item.tile {
                        old.node.runAction(hop(to: spot), forKey: "hop")
                        placedNodes[item.id] = (look, item.tile, old.node)
                    }
                    continue
                }
                let previous = placedNodes[item.id]
                previous?.node.removeFromParentNode()
                let node = Isle3DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
                node.position = spot
                buildingsRoot.addChildNode(node)
                placedNodes[item.id] = (look, item.tile, node)
                // 新落成、開箱或修復時彈一下；單純換時段不彈
                let onlyTimeChanged = previous.map { Self.lookWithoutTime($0.look) == Self.lookWithoutTime(look) } ?? false
                if !firstLoad, !onlyTimeChanged { node.runAction(popIn(node)) }
            }
            for (id, entry) in placedNodes { entry.node.opacity = stage.isFaded(id) ? 0.35 : 1 }
        }

        static func lookWithoutTime(_ look: String) -> Substring {
            look.lastIndex(of: "|").map { look[..<$0] } ?? look[...]
        }

        private func popIn(_ node: SCNNode) -> SCNAction {
            node.scale = SCNVector3(0.2, 0.2, 0.2)
            let grow = SCNAction.scale(to: 1.14, duration: 0.22)
            grow.timingMode = .easeOut
            let settle = SCNAction.scale(to: 1.0, duration: 0.16)
            settle.timingMode = .easeInEaseOut
            return .sequence([grow, settle])
        }

        private func hop(to spot: SCNVector3) -> SCNAction {
            let up = SCNAction.move(to: SCNVector3(spot.x, 0.9, spot.z), duration: 0.32)
            up.timingMode = .easeInEaseOut
            let down = SCNAction.move(to: spot, duration: 0.18)
            down.timingMode = .easeIn
            return .sequence([up, down])
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = gesture.view as? SCNView else { return }
            let loc = gesture.location(in: view)
            let hits = view.hitTest(loc, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])

            // 光束、瀑布、雲只是裝飾，不能攔走後面建築的點擊
            // 擺放中只認地塊：建築已變淡，被高樓擋住的空地也要點得到
            let tilesOnly = parent.stage.carryingID != nil
            for hit in hits where !Self.isDecoration(hit.node) {
                var current: SCNNode? = hit.node
                while let n = current {
                    if let name = n.name {
                        if !tilesOnly, name.hasPrefix("building_"),
                           let id = UUID(uuidString: String(name.dropFirst("building_".count))) {
                            parent.onSelectBuilding(id)
                            return
                        }
                        if name.hasPrefix("tile_") {
                            let parts = name.split(separator: "_")
                            if parts.count == 3, let gx = Int(parts[1]), let gy = Int(parts[2]) {
                                parent.onSelectTile(IsleTile(gx, gy))
                                return
                            }
                        }
                    }
                    current = n.parent
                }
            }
        }

        static func isDecoration(_ node: SCNNode) -> Bool {
            var current: SCNNode? = node
            while let n = current {
                if n.name == Isle3DBuildingFactory.decorationName { return true }
                current = n.parent
            }
            return false
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            let delta = gesture.translation(in: gesture.view)
            gesture.setTranslation(.zero, in: gesture.view)
            azimuthDeg -= Float(delta.x) * 0.45
            // Strictly clamp elevation above the island so user never views from underneath!
            elevationDeg = IsleCameraMath.clampedElevationDegrees(elevationDeg + Float(delta.y) * 0.32)
            applyCameraTransform()
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard gesture.state == .changed else { return }
            let scale = Float(gesture.scale)
            gesture.scale = 1.0
            distance = IsleCameraMath.clampedDistance(distance / max(0.5, scale), limit: farthest)
            applyCameraTransform()
        }
    }
}

/// 大小改變時通知鏡頭重新取景。
private final class IsleSceneKitView: SCNView {
    var onResize: ((CGSize) -> Void)?
    private var lastSize = CGSize.zero

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != lastSize else { return }
        lastSize = bounds.size
        onResize?(lastSize)
    }
}
