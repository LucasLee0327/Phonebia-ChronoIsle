import SpriteKit
import UIKit

public enum Isle25DBuildingFactory {
    public static func makeNode(
        for instance: IsleBuildingInstance,
        timeOfDay: ResolvedTimeOfDay
    ) -> SKNode {
        let root = SKNode()
        root.name = "building_\(instance.id.uuidString)"

        if instance.isGiftBox {
            populateGiftBox(into: root)
            return root
        }
        if instance.isRuined {
            populateRuins(into: root)
            return root
        }

        let def = instance.definition
        let primary = uiColor(def.primaryHex)
        let secondary = uiColor(def.secondaryHex)
        let accent = uiColor(def.accentHex)
        let lit = timeOfDay.isLit

        switch def.archetype {
        case .lighthouse:
            addIsoBox(to: root, w: 34, h: 17, height: 10, color: UIColor(white: 0.72, alpha: 1), z: 1)
            addIsoBox(to: root, w: 22, h: 11, height: 18, color: primary, y: 10, z: 2)
            addIsoBox(to: root, w: 20, h: 10, height: 16, color: secondary, y: 28, z: 3)
            addIsoBox(to: root, w: 18, h: 9, height: 14, color: primary, y: 44, z: 4)
            addIsoBox(to: root, w: 14, h: 7, height: 10, color: accent, y: 58, z: 5, glow: lit)
            addPyramid(to: root, w: 20, h: 10, height: 14, color: secondary, y: 68, z: 6)
            if lit {
                let beam = SKShapeNode(path: {
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 0, y: 63))
                    p.addLine(to: CGPoint(x: 78, y: 80))
                    p.addLine(to: CGPoint(x: 78, y: 46))
                    p.closeSubpath()
                    return p
                }())
                beam.fillColor = accent.withAlphaComponent(0.28)
                beam.strokeColor = .clear
                beam.zPosition = 7
                beam.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.14, duration: 1.6),
                    .fadeAlpha(to: 0.34, duration: 1.6)
                ])))
                root.addChild(beam)
            }

        case .windmill:
            addIsoBox(to: root, w: 30, h: 15, height: 38, color: primary, z: 1)
            addPyramid(to: root, w: 34, h: 17, height: 16, color: secondary, y: 38, z: 2)
            let wheel = SKNode()
            wheel.position = CGPoint(x: 11, y: 34)
            wheel.zPosition = 5
            for i in 0..<4 {
                let blade = SKShapeNode(rectOf: CGSize(width: 6, height: 22), cornerRadius: 2)
                blade.fillColor = accent
                blade.strokeColor = secondary
                blade.lineWidth = 1
                blade.position = CGPoint(x: 0, y: 12)
                let spoke = SKNode()
                spoke.zRotation = CGFloat(i) * (.pi / 2)
                spoke.addChild(blade)
                wheel.addChild(spoke)
            }
            wheel.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 5.0)))
            root.addChild(wheel)

        case .sakuraCabin:
            addIsoBox(to: root, w: 32, h: 16, height: 22, color: primary, x: -7, z: 1)
            addPyramid(to: root, w: 38, h: 19, height: 16, color: secondary, x: -7, y: 22, z: 2)
            let trunk = SKShapeNode(rectOf: CGSize(width: 5, height: 16))
            trunk.fillColor = UIColor(red: 0.45, green: 0.28, blue: 0.19, alpha: 1)
            trunk.strokeColor = .clear
            trunk.position = CGPoint(x: 15, y: 10)
            trunk.zPosition = 3
            root.addChild(trunk)
            let canopy = SKShapeNode(circleOfRadius: 12)
            canopy.fillColor = accent
            canopy.strokeColor = secondary.withAlphaComponent(0.25)
            canopy.lineWidth = 1
            canopy.position = CGPoint(x: 15, y: 24)
            canopy.zPosition = 4
            root.addChild(canopy)

        case .observatory:
            addIsoBox(to: root, w: 36, h: 18, height: 26, color: primary, z: 1)
            let dome = SKShapeNode(circleOfRadius: 16)
            dome.fillColor = secondary
            dome.strokeColor = UIColor.white.withAlphaComponent(0.25)
            dome.lineWidth = 1
            dome.position = CGPoint(x: 0, y: 30)
            dome.zPosition = 3
            root.addChild(dome)
            let scope = SKShapeNode(rectOf: CGSize(width: 14, height: 5), cornerRadius: 2)
            scope.fillColor = accent
            scope.strokeColor = .clear
            scope.zRotation = 0.55
            scope.position = CGPoint(x: 10, y: 40)
            scope.zPosition = 4
            root.addChild(scope)

        case .ramenStall:
            addIsoBox(to: root, w: 40, h: 20, height: 24, color: primary, z: 1)
            addIsoBox(to: root, w: 44, h: 22, height: 7, color: secondary, y: 24, z: 2)
            addIsoBox(to: root, w: 18, h: 9, height: 9, color: accent, y: 31, z: 3, glow: lit)
            for lx in [-14.0, 14.0] {
                let lant = SKShapeNode(ellipseOf: CGSize(width: 7, height: 10))
                lant.fillColor = UIColor(red: 1.0, green: 0.42, blue: 0.34, alpha: 1)
                lant.strokeColor = .clear
                lant.position = CGPoint(x: lx, y: 17)
                lant.zPosition = 5
                root.addChild(lant)
            }

        case .ferrisWheel:
            addIsoBox(to: root, w: 38, h: 19, height: 7, color: UIColor(white: 0.65, alpha: 1), z: 1)
            let wheel = SKNode()
            wheel.position = CGPoint(x: 0, y: 36)
            wheel.zPosition = 4
            let ring = SKShapeNode(circleOfRadius: 20)
            ring.strokeColor = primary
            ring.lineWidth = 2.5
            ring.fillColor = .clear
            wheel.addChild(ring)
            let colors: [UIColor] = [secondary, accent, .cyan, .systemGreen, .systemPurple, .systemOrange]
            for i in 0..<6 {
                let a = CGFloat(i) * (.pi * 2 / 6)
                let pod = SKShapeNode(circleOfRadius: 4.5)
                pod.fillColor = colors[i]
                pod.strokeColor = .white.withAlphaComponent(0.35)
                pod.lineWidth = 0.8
                pod.position = CGPoint(x: cos(a) * 20, y: sin(a) * 20)
                wheel.addChild(pod)
            }
            wheel.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 9.0)))
            root.addChild(wheel)

        case .glassLibrary:
            addIsoBox(to: root, w: 38, h: 19, height: 7, color: UIColor(white: 0.82, alpha: 1), z: 1)
            addIsoBox(to: root, w: 22, h: 11, height: 30, color: accent, y: 7, z: 2, glow: lit)
            addIsoBox(to: root, w: 34, h: 17, height: 24, color: primary.withAlphaComponent(0.55), y: 7, z: 3)
            addIsoBox(to: root, w: 24, h: 12, height: 14, color: primary.withAlphaComponent(0.65), y: 31, z: 4)

        case .bakery:
            addIsoBox(to: root, w: 38, h: 19, height: 24, color: primary, z: 1)
            addPyramid(to: root, w: 42, h: 21, height: 16, color: secondary, y: 24, z: 2)
            addIsoBox(to: root, w: 7, h: 3.5, height: 14, color: secondary, x: 10, y: 28, z: 3)

        case .onsenInn:
            addIsoBox(to: root, w: 38, h: 19, height: 10, color: UIColor(red: 0.39, green: 0.45, blue: 0.55, alpha: 1), x: 0, y: 0, z: 1)
            addIsoBox(to: root, w: 28, h: 14, height: 4, color: accent, x: 0, y: 9, z: 2, glow: lit)
            addIsoBox(to: root, w: 30, h: 15, height: 18, color: primary, x: -4, y: 11, z: 3)
            addPyramid(to: root, w: 36, h: 18, height: 14, color: secondary, x: -4, y: 29, z: 4)

        case .goldenMonument:
            addIsoBox(to: root, w: 38, h: 19, height: 8, color: primary, z: 1)
            addIsoBox(to: root, w: 26, h: 13, height: 7, color: primary, y: 8, z: 2)
            let mono = SKNode()
            mono.zPosition = 4
            addIsoBox(to: mono, w: 14, h: 7, height: 42, color: secondary, y: 18, z: 1, glow: true)
            mono.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 4, duration: 1.4),
                .moveBy(x: 0, y: -4, duration: 1.4)
            ])))
            root.addChild(mono)
        }

        if lit && def.archetype != .goldenMonument && def.archetype != .glassLibrary {
            let win = SKShapeNode(rectOf: CGSize(width: 6, height: 6), cornerRadius: 1)
            win.fillColor = UIColor(red: 1.0, green: 0.88, blue: 0.52, alpha: 0.92)
            win.strokeColor = .clear
            win.position = CGPoint(x: -5, y: 12)
            win.zPosition = 8
            root.addChild(win)
        }
        return root
    }

    private static func populateGiftBox(into root: SKNode) {
        let holder = SKNode()
        addIsoBox(to: holder, w: 28, h: 14, height: 22, color: UIColor(red: 0.98, green: 0.75, blue: 0.14, alpha: 1), z: 2, glow: true)
        addIsoBox(to: holder, w: 32, h: 16, height: 6, color: UIColor(red: 0.99, green: 0.94, blue: 0.54, alpha: 1), y: 20, z: 3)
        let ribbon = SKShapeNode(rectOf: CGSize(width: 6, height: 24), cornerRadius: 1)
        ribbon.fillColor = UIColor(red: 0.96, green: 0.25, blue: 0.37, alpha: 1)
        ribbon.strokeColor = .clear
        ribbon.position = CGPoint(x: 0, y: 13)
        ribbon.zPosition = 5
        holder.addChild(ribbon)
        holder.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 6, duration: 0.6),
            .moveBy(x: 0, y: -6, duration: 0.6)
        ])))
        root.addChild(holder)
    }

    private static func populateRuins(into root: SKNode) {
        addIsoBox(to: root, w: 28, h: 14, height: 10, color: UIColor(red: 0.34, green: 0.37, blue: 0.42, alpha: 1), x: -5, z: 1)
        addIsoBox(to: root, w: 20, h: 10, height: 8, color: UIColor(red: 0.24, green: 0.26, blue: 0.30, alpha: 1), x: 8, y: 0, z: 2)
        let ember = SKShapeNode(circleOfRadius: 4)
        ember.fillColor = UIColor(red: 0.98, green: 0.45, blue: 0.09, alpha: 1)
        ember.strokeColor = .clear
        ember.position = CGPoint(x: 0, y: 8)
        ember.zPosition = 4
        ember.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.45, duration: 0.6),
            .fadeAlpha(to: 1.0, duration: 0.6)
        ])))
        root.addChild(ember)

        let puff = SKShapeNode(circleOfRadius: 6)
        puff.fillColor = UIColor(white: 0.65, alpha: 0.52)
        puff.strokeColor = .clear
        puff.position = CGPoint(x: 0, y: 16)
        puff.zPosition = 6
        puff.run(.repeatForever(.sequence([
            .group([
                .moveBy(x: 4, y: 26, duration: 1.8),
                .scale(to: 1.8, duration: 1.8),
                .fadeOut(withDuration: 1.8)
            ]),
            .run {
                puff.position = CGPoint(x: 0, y: 16)
                puff.setScale(1.0)
                puff.alpha = 1.0
            }
        ])))
        root.addChild(puff)
    }

    // MARK: - Isometric Primitives (Monument-Valley crisp shading)

    private static func addIsoBox(
        to parent: SKNode,
        w: CGFloat,
        h: CGFloat,
        height: CGFloat,
        color: UIColor,
        x: CGFloat = 0,
        y: CGFloat = 0,
        z: CGFloat = 0,
        glow: Bool = false
    ) {
        let hw = w * 0.5
        let hh = h * 0.5

        let leftPath = CGMutablePath()
        leftPath.move(to: CGPoint(x: x - hw, y: y))
        leftPath.addLine(to: CGPoint(x: x, y: y - hh))
        leftPath.addLine(to: CGPoint(x: x, y: y - hh + height))
        leftPath.addLine(to: CGPoint(x: x - hw, y: y + height))
        leftPath.closeSubpath()
        let left = SKShapeNode(path: leftPath)
        left.fillColor = adjust(color, factor: glow ? 1.0 : 0.90)
        left.strokeColor = UIColor.black.withAlphaComponent(0.08)
        left.lineWidth = 0.5
        left.zPosition = z
        parent.addChild(left)

        let rightPath = CGMutablePath()
        rightPath.move(to: CGPoint(x: x, y: y - hh))
        rightPath.addLine(to: CGPoint(x: x + hw, y: y))
        rightPath.addLine(to: CGPoint(x: x + hw, y: y + height))
        rightPath.addLine(to: CGPoint(x: x, y: y - hh + height))
        rightPath.closeSubpath()
        let right = SKShapeNode(path: rightPath)
        right.fillColor = adjust(color, factor: glow ? 0.92 : 0.72)
        right.strokeColor = UIColor.black.withAlphaComponent(0.08)
        right.lineWidth = 0.5
        right.zPosition = z
        parent.addChild(right)

        let topPath = CGMutablePath()
        topPath.move(to: CGPoint(x: x, y: y + hh + height))
        topPath.addLine(to: CGPoint(x: x + hw, y: y + height))
        topPath.addLine(to: CGPoint(x: x, y: y - hh + height))
        topPath.addLine(to: CGPoint(x: x - hw, y: y + height))
        topPath.closeSubpath()
        let top = SKShapeNode(path: topPath)
        top.fillColor = adjust(color, factor: glow ? 1.08 : 1.08)
        top.strokeColor = UIColor.white.withAlphaComponent(0.14)
        top.lineWidth = 0.5
        top.zPosition = z + 0.1
        parent.addChild(top)
    }

    private static func addPyramid(
        to parent: SKNode,
        w: CGFloat,
        h: CGFloat,
        height: CGFloat,
        color: UIColor,
        x: CGFloat = 0,
        y: CGFloat = 0,
        z: CGFloat = 0
    ) {
        let hw = w * 0.5
        let hh = h * 0.5
        let apex = CGPoint(x: x, y: y + height)

        let lPath = CGMutablePath()
        lPath.move(to: CGPoint(x: x - hw, y: y))
        lPath.addLine(to: CGPoint(x: x, y: y - hh))
        lPath.addLine(to: apex)
        lPath.closeSubpath()
        let left = SKShapeNode(path: lPath)
        left.fillColor = adjust(color, factor: 1.06)
        left.strokeColor = UIColor.white.withAlphaComponent(0.1)
        left.lineWidth = 0.5
        left.zPosition = z
        parent.addChild(left)

        let rPath = CGMutablePath()
        rPath.move(to: CGPoint(x: x, y: y - hh))
        rPath.addLine(to: CGPoint(x: x + hw, y: y))
        rPath.addLine(to: apex)
        rPath.closeSubpath()
        let right = SKShapeNode(path: rPath)
        right.fillColor = adjust(color, factor: 0.78)
        right.strokeColor = UIColor.black.withAlphaComponent(0.1)
        right.lineWidth = 0.5
        right.zPosition = z
        parent.addChild(right)
    }

    private static func adjust(_ color: UIColor, factor: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(
            red: min(1.0, max(0.0, r * factor)),
            green: min(1.0, max(0.0, g * factor)),
            blue: min(1.0, max(0.0, b * factor)),
            alpha: a
        )
    }

    private static func uiColor(_ hex: String) -> UIColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        return UIColor(
            red: CGFloat((int >> 16) & 0xFF) / 255.0,
            green: CGFloat((int >> 8) & 0xFF) / 255.0,
            blue: CGFloat(int & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}
