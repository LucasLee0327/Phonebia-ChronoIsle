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
            context.coordinator.updateIslandColors(timeOfDay: timeOfDay)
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
        private var lastBuildingsSignature: String = ""
        private var tileNodes: [String: SCNNode] = [:]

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
            switch timeOfDay {
            case .dawn:
                scene.background.contents = makeSkyImage(
                    top: UIColor(red: 0.18, green: 0.16, blue: 0.37, alpha: 1.0),
                    mid: UIColor(red: 0.75, green: 0.42, blue: 0.52, alpha: 1.0),
                    bot: UIColor(red: 0.97, green: 0.69, blue: 0.58, alpha: 1.0)
                )
                sunNode?.light?.color = UIColor(red: 1.0, green: 0.86, blue: 0.72, alpha: 1.0)
                sunNode?.light?.intensity = 950
                ambientNode?.light?.color = UIColor(red: 0.68, green: 0.58, blue: 0.74, alpha: 1.0)
                ambientNode?.light?.intensity = 460
            case .day:
                scene.background.contents = makeSkyImage(
                    top: UIColor(red: 0.14, green: 0.39, blue: 0.92, alpha: 1.0),
                    mid: UIColor(red: 0.38, green: 0.65, blue: 0.98, alpha: 1.0),
                    bot: UIColor(red: 0.73, green: 0.90, blue: 0.99, alpha: 1.0)
                )
                sunNode?.light?.color = UIColor(red: 1.0, green: 0.97, blue: 0.88, alpha: 1.0)
                sunNode?.light?.intensity = 1250
                ambientNode?.light?.color = UIColor(red: 0.80, green: 0.90, blue: 1.0, alpha: 1.0)
                ambientNode?.light?.intensity = 520
            case .dusk:
                scene.background.contents = makeSkyImage(
                    top: UIColor(red: 0.12, green: 0.11, blue: 0.29, alpha: 1.0),
                    mid: UIColor(red: 0.62, green: 0.09, blue: 0.30, alpha: 1.0),
                    bot: UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1.0)
                )
                sunNode?.light?.color = UIColor(red: 1.0, green: 0.76, blue: 0.48, alpha: 1.0)
                sunNode?.light?.intensity = 980
                ambientNode?.light?.color = UIColor(red: 0.46, green: 0.36, blue: 0.60, alpha: 1.0)
                ambientNode?.light?.intensity = 400
            case .night:
                scene.background.contents = makeSkyImage(
                    top: UIColor(red: 0.02, green: 0.04, blue: 0.09, alpha: 1.0),
                    mid: UIColor(red: 0.06, green: 0.11, blue: 0.21, alpha: 1.0),
                    bot: UIColor(red: 0.12, green: 0.16, blue: 0.30, alpha: 1.0)
                )
                sunNode?.light?.color = UIColor(red: 0.65, green: 0.80, blue: 1.0, alpha: 1.0)
                sunNode?.light?.intensity = 560
                ambientNode?.light?.color = UIColor(red: 0.24, green: 0.34, blue: 0.56, alpha: 1.0)
                ambientNode?.light?.intensity = 340
            }
        }

        private func makeSkyImage(top: UIColor, mid: UIColor, bot: UIColor) -> UIImage {
            let size = CGSize(width: 64, height: 256)
            return UIGraphicsImageRenderer(size: size).image { ctx in
                let colors = [top.cgColor, mid.cgColor, bot.cgColor] as CFArray
                let locs: [CGFloat] = [0.0, 0.55, 1.0]
                if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) {
                    ctx.cgContext.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
                }
            }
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

            // Soil strata rim
            let soil = SCNBox(width: 5.04, height: 0.30, length: 5.04, chamferRadius: 0.06)
            let soilMat = SCNMaterial()
            soilMat.diffuse.contents = UIColor(red: 0.54, green: 0.36, blue: 0.25, alpha: 1.0)
            soilMat.roughness.contents = 0.95
            soil.materials = [soilMat]
            let soilNode = SCNNode(geometry: soil)
            soilNode.position = SCNVector3(0, -0.32, 0)
            islandRoot.addChildNode(soilNode)

            // Tapered floating rocky underside
            let keel = SCNCone(topRadius: 3.15, bottomRadius: 0.45, height: 2.05)
            keel.radialSegmentCount = 8
            let keelMat = SCNMaterial()
            keelMat.diffuse.contents = UIColor(red: 0.28, green: 0.35, blue: 0.45, alpha: 1.0)
            keelMat.roughness.contents = 0.92
            keel.materials = [keelMat]
            let keelNode = SCNNode(geometry: keel)
            keelNode.eulerAngles = SCNVector3(0, Float.pi / 8, 0)
            keelNode.position = SCNVector3(0, -1.48, 0)
            islandRoot.addChildNode(keelNode)

            // Glowing underside sky crystal
            let crystal = SCNCone(topRadius: 0.28, bottomRadius: 0.02, height: 0.62)
            crystal.radialSegmentCount = 6
            let cMat = SCNMaterial()
            cMat.diffuse.contents = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1.0)
            cMat.emission.contents = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.85)
            crystal.materials = [cMat]
            let cNode = SCNNode(geometry: crystal)
            cNode.position = SCNVector3(0, -2.58, 0)
            islandRoot.addChildNode(cNode)

            // Cascading waterfall off right edge (x = 2.53, z = 0)
            let wf = SCNBox(width: 0.06, height: 2.55, length: 0.72, chamferRadius: 0.02)
            let wfMat = SCNMaterial()
            wfMat.diffuse.contents = UIColor(red: 0.49, green: 0.83, blue: 0.99, alpha: 0.82)
            wfMat.emission.contents = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.35)
            wfMat.transparency = 0.78
            wf.materials = [wfMat]
            let wfNode = SCNNode(geometry: wf)
            wfNode.position = SCNVector3(2.54, -1.25, 0)
            islandRoot.addChildNode(wfNode)

            // Floating mist particles at waterfall base
            let mist = SCNParticleSystem()
            mist.birthRate = 9
            mist.particleLifeSpan = 1.6
            mist.particleSize = 0.26
            mist.particleVelocity = 0.35
            mist.spreadingAngle = 35
            mist.particleColor = UIColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 0.42)
            mist.blendMode = .alpha
            let mistNode = SCNNode()
            mistNode.position = SCNVector3(2.58, -2.42, 0)
            mistNode.addParticleSystem(mist)
            islandRoot.addChildNode(mistNode)

            // 3 gently bobbing satellite mini-islands
            let sats: [(Float, Float, Float, CGFloat)] = [
                (-3.55, -0.45, 0.8, 0.56),
                (3.60, -0.75, -0.9, 0.62),
                (-1.25, -2.15, 2.3, 0.44),
            ]
            for (idx, sat) in sats.enumerated() {
                let sRoot = SCNNode()
                sRoot.position = SCNVector3(sat.0, sat.1, sat.2)
                let top = SCNBox(width: sat.3, height: sat.3 * 0.32, length: sat.3, chamferRadius: 0.04)
                let tMat = SCNMaterial()
                tMat.diffuse.contents = UIColor(red: 0.45, green: 0.78, blue: 0.62, alpha: 1.0)
                top.materials = [tMat]
                sRoot.addChildNode(SCNNode(geometry: top))

                let bot = SCNCone(topRadius: sat.3 * 0.48, bottomRadius: 0.06, height: sat.3 * 0.85)
                bot.radialSegmentCount = 6
                bot.materials = [keelMat]
                let bNode = SCNNode(geometry: bot)
                bNode.position = SCNVector3(0, -Float(sat.3) * 0.52, 0)
                sRoot.addChildNode(bNode)

                let up = SCNAction.moveBy(x: 0, y: 0.22, z: 0, duration: 1.8 + Double(idx) * 0.35)
                up.timingMode = .easeInEaseOut
                sRoot.runAction(.repeatForever(.sequence([up, up.reversed()])))
                islandRoot.addChildNode(sRoot)
            }

            updateIslandColors(timeOfDay: timeOfDay)
        }

        func updateIslandColors(timeOfDay: ResolvedTimeOfDay) {
            let grassA: UIColor
            let grassB: UIColor
            switch timeOfDay {
            case .dawn:
                grassA = UIColor(red: 0.47, green: 0.80, blue: 0.62, alpha: 1.0)
                grassB = UIColor(red: 0.41, green: 0.74, blue: 0.57, alpha: 1.0)
            case .day:
                grassA = UIColor(red: 0.45, green: 0.78, blue: 0.62, alpha: 1.0)
                grassB = UIColor(red: 0.38, green: 0.72, blue: 0.56, alpha: 1.0)
            case .dusk:
                grassA = UIColor(red: 0.38, green: 0.66, blue: 0.50, alpha: 1.0)
                grassB = UIColor(red: 0.33, green: 0.60, blue: 0.45, alpha: 1.0)
            case .night:
                grassA = UIColor(red: 0.19, green: 0.43, blue: 0.41, alpha: 1.0)
                grassB = UIColor(red: 0.16, green: 0.38, blue: 0.36, alpha: 1.0)
            }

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

            let signature = "\(timeOfDay.rawValue)|" + buildings.map {
                "\($0.id.uuidString):\($0.buildingKey):\($0.gridX),\($0.gridY):\($0.isGiftBox):\($0.isRuined)"
            }.joined(separator: ";")
            guard signature != lastBuildingsSignature else { return }
            lastBuildingsSignature = signature

            guard let buildingsRoot else { return }
            buildingsRoot.childNodes.forEach { $0.removeFromParentNode() }

            for item in buildings {
                let node = Isle3DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
                node.position = SCNVector3(Float(item.gridX) - 2.0, 0.005, Float(item.gridY) - 2.0)
                buildingsRoot.addChildNode(node)
            }
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = gesture.view as? SCNView else { return }
            let loc = gesture.location(in: view)
            let hits = view.hitTest(loc, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])

            for hit in hits {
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
