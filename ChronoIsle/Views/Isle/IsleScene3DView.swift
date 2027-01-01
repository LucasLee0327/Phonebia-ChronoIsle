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
        // 屋簷下、牆腳邊淡淡的暗角，模型才坐得穩
        cameraNode.camera?.screenSpaceAmbientOcclusionIntensity = 0.8
        cameraNode.camera?.screenSpaceAmbientOcclusionRadius = 0.22
        cameraNode.camera?.screenSpaceAmbientOcclusionBias = 0.02
        cameraNode.camera?.screenSpaceAmbientOcclusionDepthThreshold = 0.12
        cameraNode.camera?.screenSpaceAmbientOcclusionNormalThreshold = 0.3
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

        // 島體、建築、提示標記都掛在這個節點下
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
            if coordinator.lands == stage.lands { coordinator.rebuildScenery(timeOfDay: stage.timeOfDay) }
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
        private var ground = IsleGroundMap([])
        private var markNodes: [IsleTile: (kind: IsleStage.Mark, node: SCNNode)] = [:]
        private var sceneryRoot = SCNNode()
        private var sceneryTask: Task<Void, Never>?
        private var placedNodes: [UUID: (look: String, item: IsleBuildingInstance, node: SCNNode)] = [:]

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
            let framing = IsleGeometry.framing(stage.focus, plots: stage.lands.map(\.plot))
            let overview = IsleGeometry.framing(.all, plots: stage.lands.map(\.plot))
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
            self.lands = lands
            ground = IsleGroundMap(lands)
            rebuildScenery(timeOfDay: timeOfDay)
        }

        private func spot(_ tile: IsleTile, lift: Float) -> SCNVector3 {
            let p = IsleGeometry.position(of: tile)
            return SCNVector3(p.x, Float(ground.level(tile)) * IsleGeometry.levelHeight + lift, p.z)
        }

        /// 背景做好的網格交回主執行緒時用；交出來之前沒有別人碰過它。
        private struct Parcel: @unchecked Sendable { let node: SCNNode }

        /// 地形、瀑布、衛星小島與雲；燈光會隨時段亮起，所以換時段時重建。
        func rebuildScenery(timeOfDay: ResolvedTimeOfDay) {
            sceneryTask?.cancel()
            let old = sceneryRoot
            sceneryRoot = SCNNode()
            sceneryRoot.name = "scenery"
            islandRoot?.addChildNode(sceneryRoot)
            let map = ground, focus = parent.stage.focus
            var waiting: [(terrain: IsleTerrain, holder: SCNNode)] = []
            for (index, land) in lands.enumerated() {
                let center = IsleGeometry.position(of: land.plot)
                let holder = SCNNode()
                holder.position = SCNVector3(center.x, 0, center.z)
                sceneryRoot.addChildNode(holder)
                addScenery(around: land, to: holder, timeOfDay: timeOfDay, isLively: index < 8)
                let terrain = IsleTerrain(land, in: map, time: timeOfDay)
                // 正在看的那塊馬上要有，其他的在背景補上
                if focus == .plot(land.plot) || lands.count == 1 || Self.isMeshReady(terrain) {
                    holder.addChildNode(Self.mesh(for: terrain))
                } else {
                    waiting.append((terrain, holder))
                }
            }
            guard !waiting.isEmpty else {
                old.removeFromParentNode()
                return
            }
            sceneryTask = Task { @MainActor in
                for entry in waiting {
                    let terrain = entry.terrain
                    let parcel = await Task.detached(priority: .userInitiated) { Parcel(node: Self.mesh(for: terrain)) }.value
                    guard !Task.isCancelled else { break }
                    entry.holder.addChildNode(parcel.node)
                }
                // 換時段時，舊的留到新的都好了才拿掉，畫面不會閃
                old.removeFromParentNode()
            }
        }

        private nonisolated static func isMeshReady(_ terrain: IsleTerrain) -> Bool {
            Isle3DBuildingFactory.isCached("plate|\(terrain.artKey)")
        }

        private nonisolated static func mesh(for terrain: IsleTerrain) -> SCNNode {
            let key = "plate|\(terrain.artKey)"
            let node = Isle3DBuildingFactory.isCached(key)
                ? Isle3DBuildingFactory.meshNode([], cacheKey: key)
                : Isle3DBuildingFactory.meshNode(terrain.model(.sky, tall: true).fixed, cacheKey: key)
            node.name = plateName
            return node
        }

        nonisolated static let plateName = "plate"

        /// 一塊板塊周邊的小景。衛星小島與雲只放在面向天空的那一側，才不會卡進隔壁。
        private func addScenery(around land: IsleLand, to holder: SCNNode, timeOfDay: ResolvedTimeOfDay, isLively: Bool) {
            let plot = land.plot
            func isOpen(_ dx: Int, _ dy: Int) -> Bool { !ground.owns(IslePlot(plot.x + dx, plot.y + dy)) }

            for (index, fall) in IsleTerrain(land, in: ground, time: timeOfDay).falls.enumerated() where isLively && index < 3 {
                let spray = SCNNode()
                spray.position = SCNVector3(fall.x, 0, fall.z)
                spray.eulerAngles = SCNVector3(0, fall.yaw, 0)
                addWaterfallSpray(to: spray)
                holder.addChildNode(spray)
            }

            // 主板塊旁三座緩緩浮沉的衛星小島
            let islets: [(Float, Float, Float, Float, Bool)] = [
                (-5.3, -0.45, 1.5, 1.35, isOpen(-1, 0)), (5.2, -0.85, -3.2, 1.35, isOpen(1, 0)), (-2.6, -1.9, 5.0, 1.1, isOpen(0, 1)),
            ]
            for (kind, spec) in islets.enumerated() where plot == .home && spec.4 {
                let node = Isle3DBuildingFactory.meshNode(
                    IsleScenery.islet(kind, time: timeOfDay).fixed, cacheKey: "scenery|\(timeOfDay.rawValue)|islet\(kind)"
                )
                node.position = SCNVector3(spec.0, spec.1, spec.2)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                float(node, height: 0.18, seconds: 1.9 + Double(kind) * 0.4)
                holder.addChildNode(node)
            }

            let clouds: [(Float, Float, Float, Float, Bool)] = [
                (-4.7, -1.7, -4.6, 1.9, isOpen(-1, 0) && isOpen(0, -1) && isOpen(-1, -1)), (5.4, -1.9, 2.4, 1.5, isOpen(1, 0)),
                (1.0, -2.6, 5.2, 1.7, isOpen(0, 1)), (-6.2, 0.6, -3.0, 1.1, isOpen(-1, 0)),
            ]
            for (index, spec) in clouds.enumerated() where isLively && spec.4 {
                let node = Isle3DBuildingFactory.meshNode(IsleScenery.cloud(seed: index).fixed, cacheKey: "scenery|cloud\(index)")
                node.name = Isle3DBuildingFactory.decorationName
                node.position = SCNVector3(spec.0, spec.1, spec.2)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                node.castsShadow = false
                let drift = SCNAction.moveBy(x: 0.7, y: 0.05, z: -0.35, duration: 11 + Double(index) * 2.5)
                drift.timingMode = .easeInEaseOut
                node.runAction(.repeatForever(.sequence([drift, drift.reversed()])))
                holder.addChildNode(node)
            }

            if timeOfDay == .night, isLively { holder.addChildNode(fireflies()) }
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
            drops.emittingDirection = SCNVector3(0, -1, 0.05)
            drops.acceleration = SCNVector3(0, -2.6, 0)
            drops.spreadingAngle = 3
            drops.emitterShape = SCNBox(width: 0.40, height: 0.02, length: 0.04, chamferRadius: 0)
            drops.particleColor = UIColor(white: 1, alpha: 0.75)
            drops.blendMode = .alpha
            let dropNode = SCNNode()
            dropNode.position = SCNVector3(0, -0.12, 0)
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
            mistNode.position = SCNVector3(0, -2.35, 0.08)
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
            glow.emitterShape = SCNBox(width: 6.6, height: 0.5, length: 6.6, chamferRadius: 0)
            glow.particleColor = UIColor(red: 1.0, green: 0.92, blue: 0.55, alpha: 0.9)
            glow.blendMode = .additive
            let node = SCNNode()
            node.position = SCNVector3(0, 0.55, 0)
            node.addParticleSystem(glow)
            return node
        }

        /// 提示標記：浮在地面上的半透明方塊，只有需要的格子才有。
        private func syncMarks(_ marks: [IsleTile: IsleStage.Mark]) {
            for (tile, entry) in markNodes where marks[tile] != entry.kind {
                entry.node.removeFromParentNode()
                markNodes[tile] = nil
            }
            for (tile, kind) in marks where markNodes[tile] == nil {
                let node = SCNNode(geometry: Self.markGeometry(kind))
                node.name = Isle3DBuildingFactory.decorationName
                node.position = spot(tile, lift: 0.03)
                node.castsShadow = false
                node.renderingOrder = 5
                islandRoot?.addChildNode(node)
                markNodes[tile] = (kind, node)
            }
        }

        private static var markGeometries: [IsleStage.Mark: SCNGeometry] = [:]

        private static func markGeometry(_ kind: IsleStage.Mark) -> SCNGeometry {
            if let hit = markGeometries[kind] { return hit }
            let box = SCNBox(width: 0.93, height: 0.022, length: 0.93, chamferRadius: 0.011)
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = kind.color
            material.transparency = kind == .clear || kind == .crowded ? 0.48 : 0.62
            material.writesToDepthBuffer = false
            box.materials = [material]
            markGeometries[kind] = box
            return box
        }

        func syncBuildings(_ stage: IsleStage) {
            let buildings = stage.buildings, timeOfDay = stage.timeOfDay
            syncMarks(stage.marks)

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
                let place = spot(item.tile, lift: 0.005)
                let previous = placedNodes[item.id]
                if let old = previous, old.look == look {
                    if old.item.tile != item.tile { old.node.runAction(hop(to: place), forKey: "hop") }
                    if old.item.turn != item.turn {
                        let swing = SCNAction.rotateTo(x: 0, y: Self.yaw(item), z: 0, duration: 0.32, usesShortestUnitArc: true)
                        swing.timingMode = .easeInEaseOut
                        old.node.runAction(swing, forKey: "turn")
                    }
                    placedNodes[item.id] = (look, item, old.node)
                    continue
                }
                previous?.node.removeFromParentNode()
                let node = Isle3DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
                node.position = place
                node.eulerAngles = SCNVector3(0, Float(Self.yaw(item)), 0)
                buildingsRoot.addChildNode(node)
                placedNodes[item.id] = (look, item, node)
                // 新落成、開箱或修復時彈一下；單純換時段不彈
                let onlyTimeChanged = previous.map { Self.lookWithoutTime($0.look) == Self.lookWithoutTime(look) } ?? false
                if !firstLoad, !onlyTimeChanged { node.runAction(popIn(node)) }
            }
            for (id, entry) in placedNodes { entry.node.opacity = stage.isFaded(id) ? 0.35 : 1 }
        }

        private static func yaw(_ item: IsleBuildingInstance) -> CGFloat { CGFloat(item.turn) * .pi / 2 }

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
            let up = SCNAction.move(to: SCNVector3(spot.x, spot.y + 0.9, spot.z), duration: 0.32)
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
                        if name == Self.plateName {
                            // 地面是一整片，用點到的世界座標換算是哪一格
                            let p = hit.worldCoordinates, n = hit.worldNormal
                            // 點在高台側面時往內縮一點，才會算到高台那格
                            guard let tile = IsleGeometry.tile(atX: p.x - n.x * 0.05, z: p.z - n.z * 0.05), ground.cell(tile) != nil else { return }
                            if !tilesOnly, let standing = parent.stage.buildings.first(where: { $0.cells.contains(tile) }) {
                                parent.onSelectBuilding(standing.id)
                            } else if ground.isBuildable(tile) {
                                parent.onSelectTile(tile)
                            }
                            return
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
