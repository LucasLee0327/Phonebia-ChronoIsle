import SpriteKit
import SwiftUI

public struct IsleScene25DView: UIViewRepresentable {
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

    public func makeUIView(context: Context) -> SKView {
        let view = SKView(frame: .zero)
        view.ignoresSiblingOrder = true
        view.preferredFramesPerSecond = 60

        let scene = ChronoIsle25DScene(size: CGSize(width: 400, height: 340))
        scene.scaleMode = .resizeFill
        scene.onSelectBuilding = { [weak coord = context.coordinator] id in coord?.parent.onSelectBuilding(id) }
        scene.onSelectTile = { [weak coord = context.coordinator] x, y in coord?.parent.onSelectTile(x, y) }
        view.presentScene(scene)
        context.coordinator.scene = scene

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(pinch)

        scene.configure(
            buildings: buildings,
            timeOfDay: timeOfDay,
            selectedBuildingID: selectedBuildingID,
            selectedTile: selectedTile,
            moveSourceID: moveSourceID
        )
        return view
    }

    public func updateUIView(_ view: SKView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.scene?.configure(
            buildings: buildings,
            timeOfDay: timeOfDay,
            selectedBuildingID: selectedBuildingID,
            selectedTile: selectedTile,
            moveSourceID: moveSourceID
        )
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
            cam.position.x = max(-140, min(140, cam.position.x - delta.x * scale))
            cam.position.y = max(-110, min(110, cam.position.y + delta.y * scale))
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let scene, let cam = scene.camera, gesture.state == .changed else { return }
            let factor = max(0.5, gesture.scale)
            gesture.scale = 1.0
            let next = max(0.65, min(1.55, cam.xScale / factor))
            cam.setScale(next)
        }
    }
}

public final class ChronoIsle25DScene: SKScene {
    private let tileW: CGFloat = 66
    private let tileH: CGFloat = 33
    private let islandLayer = SKNode()
    private let buildingLayer = SKNode()
    private var tileShapes: [String: SKShapeNode] = [:]
    private var currentSignature: String = ""
    private var lastTime: ResolvedTimeOfDay?
    private let camNode = SKCameraNode()

    var onSelectBuilding: ((UUID) -> Void)?
    var onSelectTile: ((Int, Int) -> Void)?

    public override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        camera = camNode
        camNode.position = CGPoint(x: 0, y: -12)
        camNode.setScale(1.12)
        addChild(camNode)
        addChild(islandLayer)
        addChild(buildingLayer)
    }

    private func isoPoint(gx: Int, gy: Int) -> CGPoint {
        let cx = CGFloat(gx - 2)
        let cy = CGFloat(gy - 2)
        return CGPoint(
            x: (cx - cy) * (tileW * 0.5),
            y: -(cx + cy) * (tileH * 0.5)
        )
    }

    public func configure(
        buildings: [IsleBuildingInstance],
        timeOfDay: ResolvedTimeOfDay,
        selectedBuildingID: UUID?,
        selectedTile: (x: Int, y: Int)?,
        moveSourceID: UUID?
    ) {
        if lastTime != timeOfDay {
            lastTime = timeOfDay
            rebuildBase(timeOfDay: timeOfDay)
        }

        // Tile selection & move destination highlights
        let occupied = Set(buildings.map { "\($0.gridX),\($0.gridY)" })
        for gx in 0..<IsleBuildingCatalog.gridSize {
            for gy in 0..<IsleBuildingCatalog.gridSize {
                let key = "\(gx),\(gy)"
                guard let shape = tileShapes[key] else { continue }
                if moveSourceID != nil && !occupied.contains(key) {
                    shape.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
                    shape.lineWidth = 2.0
                } else if let sel = selectedTile, sel.x == gx && sel.y == gy {
                    shape.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1.0)
                    shape.lineWidth = 2.6
                } else if let selID = selectedBuildingID,
                          buildings.contains(where: { $0.id == selID && $0.gridX == gx && $0.gridY == gy }) {
                    shape.strokeColor = UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1.0)
                    shape.lineWidth = 2.6
                } else {
                    shape.strokeColor = UIColor.white.withAlphaComponent(0.18)
                    shape.lineWidth = 0.8
                }
            }
        }

        let sig = "\(timeOfDay.rawValue)|" + buildings.map {
            "\($0.id.uuidString):\($0.buildingKey):\($0.gridX),\($0.gridY):\($0.isGiftBox):\($0.isRuined)"
        }.joined(separator: ";")
        guard sig != currentSignature else { return }
        currentSignature = sig

        buildingLayer.removeAllChildren()
        for item in buildings {
            let node = Isle25DBuildingFactory.makeNode(for: item, timeOfDay: timeOfDay)
            node.position = isoPoint(gx: item.gridX, gy: item.gridY)
            // Strict top-down monotonic depth sorting so adjacent buildings never overlap/破圖
            node.zPosition = CGFloat((item.gridX + item.gridY) * 100 + 20)
            buildingLayer.addChild(node)
        }
    }

    private func rebuildBase(timeOfDay: ResolvedTimeOfDay) {
        islandLayer.removeAllChildren()
        tileShapes.removeAll()

        switch timeOfDay {
        case .dawn: backgroundColor = UIColor(red: 0.16, green: 0.24, blue: 0.39, alpha: 1.0)
        case .day: backgroundColor = UIColor(red: 0.05, green: 0.31, blue: 0.48, alpha: 1.0)
        case .dusk: backgroundColor = UIColor(red: 0.14, green: 0.16, blue: 0.30, alpha: 1.0)
        case .night: backgroundColor = UIColor(red: 0.05, green: 0.11, blue: 0.18, alpha: 1.0)
        }

        // Animated shoreline foam ring
        let foam = makeIsoDiamond(width: tileW * 5.65, height: tileH * 5.65)
        foam.fillColor = UIColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 0.20)
        foam.strokeColor = .clear
        foam.position = CGPoint(x: 0, y: -18)
        foam.zPosition = -900
        foam.run(.repeatForever(.sequence([
            .scale(to: 1.03, duration: 2.0),
            .scale(to: 0.98, duration: 2.0)
        ])))
        islandLayer.addChild(foam)

        // Sandy rim & cliff depth
        let sand = makeIsoDiamond(width: tileW * 5.35, height: tileH * 5.35)
        sand.fillColor = UIColor(red: 0.91, green: 0.82, blue: 0.63, alpha: 1.0)
        sand.strokeColor = .clear
        sand.position = CGPoint(x: 0, y: -16)
        sand.zPosition = -700
        islandLayer.addChild(sand)

        // Bobbing miniature sailboat in bottom-right ocean
        let boat = SKNode()
        let hull = SKShapeNode(rectOf: CGSize(width: 24, height: 8), cornerRadius: 3)
        hull.fillColor = UIColor(red: 0.96, green: 0.91, blue: 0.82, alpha: 1)
        hull.strokeColor = .clear
        boat.addChild(hull)
        let sail = SKShapeNode(path: {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -2, y: 4))
            p.addLine(to: CGPoint(x: -2, y: 24))
            p.addLine(to: CGPoint(x: 12, y: 5))
            p.closeSubpath()
            return p
        }())
        sail.fillColor = .white
        sail.strokeColor = .clear
        boat.addChild(sail)
        boat.position = CGPoint(x: 118, y: -96)
        boat.zPosition = -450
        boat.run(.repeatForever(.sequence([
            .moveBy(x: 8, y: 3, duration: 2.2),
            .moveBy(x: -8, y: -3, duration: 2.2)
        ])))
        islandLayer.addChild(boat)

        // Grass tiles
        let (grassA, grassB) = grassColors(for: timeOfDay)
        for gx in 0..<IsleBuildingCatalog.gridSize {
            for gy in 0..<IsleBuildingCatalog.gridSize {
                let p = isoPoint(gx: gx, gy: gy)
                let tile = makeIsoDiamond(width: tileW - 1.5, height: tileH - 1.0)
                tile.name = "tile_\(gx)_\(gy)"
                tile.fillColor = (gx + gy) % 2 == 0 ? grassA : grassB
                tile.strokeColor = UIColor.white.withAlphaComponent(0.18)
                tile.lineWidth = 0.8
                tile.position = p
                tile.zPosition = CGFloat((gx + gy) * 100)
                islandLayer.addChild(tile)
                tileShapes["\(gx),\(gy)"] = tile
            }
        }

        // Tiny strolling glowing islanders
        let colors: [UIColor] = [
            UIColor(red: 0.99, green: 0.94, blue: 0.54, alpha: 1),
            UIColor(red: 0.98, green: 0.66, blue: 0.83, alpha: 1),
            UIColor(red: 0.49, green: 0.83, blue: 0.99, alpha: 1),
        ]
        for (idx, col) in colors.enumerated() {
            let dot = SKShapeNode(circleOfRadius: 3.2)
            dot.fillColor = col
            dot.strokeColor = UIColor.black.withAlphaComponent(0.35)
            dot.lineWidth = 0.6
            dot.position = isoPoint(gx: idx + 1, gy: (idx * 2) % 4)
            dot.zPosition = 450
            dot.run(.repeatForever(.sequence([
                .moveBy(x: 24, y: -12, duration: 2.6),
                .moveBy(x: -24, y: -12, duration: 2.6),
                .moveBy(x: -24, y: 12, duration: 2.6),
                .moveBy(x: 24, y: 12, duration: 2.6),
            ])))
            islandLayer.addChild(dot)
        }
    }

    private func grassColors(for time: ResolvedTimeOfDay) -> (UIColor, UIColor) {
        switch time {
        case .dawn:
            return (UIColor(red: 0.47, green: 0.80, blue: 0.62, alpha: 1), UIColor(red: 0.41, green: 0.74, blue: 0.57, alpha: 1))
        case .day:
            return (UIColor(red: 0.45, green: 0.78, blue: 0.62, alpha: 1), UIColor(red: 0.38, green: 0.72, blue: 0.56, alpha: 1))
        case .dusk:
            return (UIColor(red: 0.38, green: 0.66, blue: 0.50, alpha: 1), UIColor(red: 0.33, green: 0.60, blue: 0.45, alpha: 1))
        case .night:
            return (UIColor(red: 0.19, green: 0.43, blue: 0.41, alpha: 1), UIColor(red: 0.16, green: 0.38, blue: 0.36, alpha: 1))
        }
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
        let loc = touch.location(in: self)
        let tappedNodes = nodes(at: loc).sorted { $0.zPosition > $1.zPosition }

        for node in tappedNodes {
            var cur: SKNode? = node
            while let n = cur {
                if let name = n.name {
                    if name.hasPrefix("building_"),
                       let id = UUID(uuidString: String(name.dropFirst("building_".count))) {
                        onSelectBuilding?(id)
                        return
                    }
                    if name.hasPrefix("tile_") {
                        let parts = name.split(separator: "_")
                        if parts.count == 3, let gx = Int(parts[1]), let gy = Int(parts[2]) {
                            onSelectTile?(gx, gy)
                            return
                        }
                    }
                }
                cur = n.parent
            }
        }
    }
}
