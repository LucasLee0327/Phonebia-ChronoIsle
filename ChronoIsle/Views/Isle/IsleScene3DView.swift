import SceneKit
import SwiftUI

public struct IsleScene3DView: UIViewRepresentable {
    public let buildings: [IsleBuildingInstance]
    public let timeOfDay: ResolvedTimeOfDay
    public let selectedBuildingID: UUID?
    public let selectedTile: (x: Int, y: Int)?
    public let moveSourceID: UUID?
    public let onSelectBuilding: (UUID) -> Void
    public let onSelectTile: (Int, Int) -> Void

    public init(
        buildings: [IsleBuildingInstance],
        timeOfDay: ResolvedTimeOfDay,
        selectedBuildingID: UUID?,
        selectedTile: (x: Int, y: Int)?,
        moveSourceID: UUID?,
        onSelectBuilding: @escaping (UUID) -> Void,
        onSelectTile: @escaping (Int, Int) -> Void
    ) {
        self.buildings = buildings
        self.timeOfDay = timeOfDay
        self.selectedBuildingID = selectedBuildingID
        self.selectedTile = selectedTile
        self.moveSourceID = moveSourceID
        self.onSelectBuilding = onSelectBuilding
        self.onSelectTile = onSelectTile
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.isPlaying = true
        view.preferredFramesPerSecond = 60

        let scene = SCNScene()
        view.scene = scene

        // Strict top-down elevated orbit camera
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 36
        cameraNode.camera?.zNear = 0.5
        cameraNode.camera?.zFar = 80
        scene.rootNode.addChildNode(cameraNode)
        context.coordinator.cameraNode = cameraNode
        context.coordinator.applyCameraTransform()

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

        context.coordinator.buildIslandGeometry(timeOfDay: timeOfDay)
        context.coordinator.applyLighting(timeOfDay: timeOfDay, scene: scene)
        context.coordinator.syncBuildings(
            buildings: buildings,
            timeOfDay: timeOfDay,
            selectedBuildingID: selectedBuildingID,
            selectedTile: selectedTile,
            moveSourceID: moveSourceID
        )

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
        if context.coordinator.lastTimeOfDay != timeOfDay {
            context.coordinator.applyLighting(timeOfDay: timeOfDay, scene: scene)
            context.coordinator.retimeIsland(timeOfDay: timeOfDay)
        }
        context.coordinator.syncBuildings(
            buildings: buildings,
            timeOfDay: timeOfDay,
            selectedBuildingID: selectedBuildingID,
            selectedTile: selectedTile,
            moveSourceID: moveSourceID
        )
    }

    @MainActor
    public final class Coordinator: NSObject {
        var parent: IsleScene3DView
        var cameraNode: SCNNode?
        var sunNode: SCNNode?
        var ambientNode: SCNNode?
        var islandRoot: SCNNode?
        var buildingsRoot: SCNNode?

        var azimuthDeg: Float = IsleCameraMath.defaultAzimuthDegrees
        var elevationDeg: Float = IsleCameraMath.defaultElevationDegrees
        var distance: Float = IsleCameraMath.defaultDistance

        var lastTimeOfDay: ResolvedTimeOfDay?
        private var tileNodes: [String: SCNNode] = [:]
        private var sceneryRoot = SCNNode()
        private var placedNodes: [UUID: (look: String, x: Int, y: Int, node: SCNNode)] = [:]

        init(parent: IsleScene3DView) {
            self.parent = parent
        }

        func applyCameraTransform() {
            guard let cameraNode else { return }
            elevationDeg = IsleCameraMath.clampedElevationDegrees(elevationDeg)
            distance = IsleCameraMath.clampedDistance(distance)
            let p = IsleCameraMath.orbitPosition(
                azimuthDegrees: azimuthDeg,
                elevationDegrees: elevationDeg,
                distance: distance,
                targetY: -0.15
            )
            cameraNode.position = SCNVector3(p.x, p.y, p.z)
            cameraNode.look(at: SCNVector3(0, -0.15, 0))
        }

        func applyLighting(timeOfDay: ResolvedTimeOfDay, scene: SCNScene) {
            lastTimeOfDay = timeOfDay
            let sky = IsleSkyPainter.palette(for: timeOfDay)
            scene.background.contents = IsleSkyPainter.backdrop(for: timeOfDay)
            scene.lightingEnvironment.contents = IsleSkyPainter.environment(for: timeOfDay)
            scene.lightingEnvironment.intensity = sky.environmentIntensity
            sunNode?.light?.color = sky.sun
            sunNode?.light?.intensity = sky.sunIntensity
            ambientNode?.light?.color = sky.ambient
            ambientNode?.light?.intensity = sky.ambientIntensity
        }

        func buildIslandGeometry(timeOfDay: ResolvedTimeOfDay) {
            guard let islandRoot else { return }
            tileNodes.removeAll()

            // 5×5 distinct bevelled grass tiles (no overlap, hardware Z-buffer!)
            for gx in 0..<IsleBuildingCatalog.gridSize {
                for gy in 0..<IsleBuildingCatalog.gridSize {
                    let cx = Float(gx) - 2.0
                    let cz = Float(gy) - 2.0
                    let tileGeo = SCNBox(width: 0.96, height: 0.18, length: 0.96, chamferRadius: 0.03)
                    let mat = SCNMaterial()
                    mat.roughness.contents = 0.85
                    mat.lightingModel = .physicallyBased
                    tileGeo.materials = [mat]

                    let tileNode = SCNNode(geometry: tileGeo)
                    tileNode.name = "tile_\(gx)_\(gy)"
                    tileNode.position = SCNVector3(cx, -0.09, cz)
                    islandRoot.addChildNode(tileNode)
                    tileNodes["\(gx),\(gy)"] = tileNode
                }
            }

            rebuildScenery(timeOfDay: timeOfDay)
            updateIslandColors(timeOfDay: timeOfDay)
        }

        /// 島體、瀑布、衛星小島與雲；燈光會隨時段亮起，所以換時段時重建。
        private func rebuildScenery(timeOfDay: ResolvedTimeOfDay) {
            sceneryRoot.removeFromParentNode()
            sceneryRoot = SCNNode()
            sceneryRoot.name = "scenery"
            islandRoot?.addChildNode(sceneryRoot)
            let key = "scenery|\(timeOfDay.rawValue)"

            sceneryRoot.addChildNode(Isle3DBuildingFactory.meshNode(
                IsleScenery.skyIsland(time: timeOfDay).fixed, cacheKey: key + "|island"
            ))
            let falls = Isle3DBuildingFactory.meshNode(IsleScenery.waterfall().fixed, cacheKey: "scenery|falls")
            falls.name = Isle3DBuildingFactory.decorationName
            sceneryRoot.addChildNode(falls)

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
            sceneryRoot.addChildNode(dropNode)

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
            sceneryRoot.addChildNode(mistNode)

            // 三座緩緩浮沉的衛星小島
            let islets: [(Float, Float, Float, Float)] = [(-3.95, -0.35, 1.0, 1.15), (3.35, -0.75, -2.6, 1.15), (-1.6, -1.95, 3.0, 0.95)]
            for (kind, spec) in islets.enumerated() {
                let node = Isle3DBuildingFactory.meshNode(
                    IsleScenery.islet(kind, time: timeOfDay).fixed, cacheKey: key + "|islet\(kind)"
                )
                node.position = SCNVector3(spec.0, spec.1, spec.2)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                float(node, height: 0.18, seconds: 1.9 + Double(kind) * 0.4)
                sceneryRoot.addChildNode(node)
            }

            let clouds: [(Float, Float, Float, Float)] = [(-3.3, -1.7, -3.2, 1.5), (3.9, -1.9, 1.7, 1.2), (0.6, -2.6, 3.7, 1.35), (-4.6, 0.6, -2.4, 0.9)]
            for (index, spec) in clouds.enumerated() {
                let node = Isle3DBuildingFactory.meshNode(IsleScenery.cloud(seed: index).fixed, cacheKey: "scenery|cloud\(index)")
                node.name = Isle3DBuildingFactory.decorationName
                node.position = SCNVector3(spec.0, spec.1, spec.2)
                node.scale = SCNVector3(spec.3, spec.3, spec.3)
                node.castsShadow = false
                let drift = SCNAction.moveBy(x: 0.7, y: 0.05, z: -0.35, duration: 11 + Double(index) * 2.5)
                drift.timingMode = .easeInEaseOut
                node.runAction(.repeatForever(.sequence([drift, drift.reversed()])))
                sceneryRoot.addChildNode(node)
            }

            if timeOfDay == .night { sceneryRoot.addChildNode(fireflies()) }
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

            for gx in 0..<IsleBuildingCatalog.gridSize {
                for gy in 0..<IsleBuildingCatalog.gridSize {
                    guard let node = tileNodes["\(gx),\(gy)"],
                          let mat = node.geometry?.firstMaterial else { continue }
                    mat.diffuse.contents = (gx + gy) % 2 == 0 ? grassA : grassB
                }
            }
        }

        func syncBuildings(
            buildings: [IsleBuildingInstance],
            timeOfDay: ResolvedTimeOfDay,
            selectedBuildingID: UUID?,
            selectedTile: (x: Int, y: Int)?,
            moveSourceID: UUID?
        ) {
            // Highlight selected tile or valid move targets
            let occupied = Set(buildings.map { "\($0.gridX),\($0.gridY)" })
            for gx in 0..<IsleBuildingCatalog.gridSize {
                for gy in 0..<IsleBuildingCatalog.gridSize {
                    guard let node = tileNodes["\(gx),\(gy)"],
                          let mat = node.geometry?.firstMaterial else { continue }
                    let key = "\(gx),\(gy)"
                    if moveSourceID != nil && !occupied.contains(key) {
                        mat.emission.contents = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.35)
                    } else if let sel = selectedTile, sel.x == gx && sel.y == gy {
                        mat.emission.contents = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.45)
                    } else if let selID = selectedBuildingID,
                              buildings.first(where: { $0.id == selID && $0.gridX == gx && $0.gridY == gy }) != nil {
                        mat.emission.contents = UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 0.42)
                    } else {
                        mat.emission.contents = UIColor.black
                    }
                }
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
                let spot = SCNVector3(Float(item.gridX) - 2.0, 0.005, Float(item.gridY) - 2.0)
                if let old = placedNodes[item.id], old.look == look {
                    if old.x != item.gridX || old.y != item.gridY {
                        old.node.runAction(hop(to: spot))
                        placedNodes[item.id] = (look, item.gridX, item.gridY, old.node)
                    }
                    continue
                }
                let previous = placedNodes[item.id]
                previous?.node.removeFromParentNode()
                let node = Isle3DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
                node.position = spot
                buildingsRoot.addChildNode(node)
                placedNodes[item.id] = (look, item.gridX, item.gridY, node)
                // 新落成、開箱或修復時彈一下；單純換時段不彈
                let onlyTimeChanged = previous.map { Self.lookWithoutTime($0.look) == Self.lookWithoutTime(look) } ?? false
                if !firstLoad, !onlyTimeChanged { node.runAction(popIn(node)) }
            }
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
            for hit in hits where !Self.isDecoration(hit.node) {
                var current: SCNNode? = hit.node
                while let n = current {
                    if let name = n.name {
                        if name.hasPrefix("building_"),
                           let id = UUID(uuidString: String(name.dropFirst("building_".count))) {
                            parent.onSelectBuilding(id)
                            return
                        }
                        if name.hasPrefix("tile_") {
                            let parts = name.split(separator: "_")
                            if parts.count == 3, let gx = Int(parts[1]), let gy = Int(parts[2]) {
                                parent.onSelectTile(gx, gy)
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
            distance = IsleCameraMath.clampedDistance(distance / max(0.5, scale))
            applyCameraTransform()
        }
    }
}
