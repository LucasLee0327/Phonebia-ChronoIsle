import SceneKit
import UIKit

public enum Isle3DBuildingFactory {
    public static func makeNode(
        for instance: IsleBuildingInstance,
        timeOfDay: ResolvedTimeOfDay
    ) -> SCNNode {
        let root = SCNNode()
        root.name = "building_\(instance.id.uuidString)"

        if instance.isGiftBox {
            populateGiftBox(into: root, id: instance.id)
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
        let winGlow = timeOfDay.windowGlowStrength

        switch def.archetype {
        case .lighthouse:
            buildLighthouse(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .windmill:
            buildWindmill(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .sakuraCabin:
            buildSakuraCabin(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .observatory:
            buildObservatory(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .ramenStall:
            buildRamenStall(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .ferrisWheel:
            buildFerrisWheel(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .glassLibrary:
            buildGlassLibrary(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .bakery:
            buildBakery(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .onsenInn:
            buildOnsenInn(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        case .goldenMonument:
            buildGoldenMonument(into: root, primary: primary, secondary: secondary, accent: accent, lit: lit, glow: winGlow)
        }

        // Propagate node name downward for reliable SceneKit hitTest walking
        return root
    }

    // MARK: - Materials

    private static func mat(
        _ color: UIColor,
        roughness: CGFloat = 0.65,
        metalness: CGFloat = 0.05,
        emission: UIColor? = nil,
        transparency: CGFloat = 1.0
    ) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        m.lightingModel = .physicallyBased
        if let emission {
            m.emission.contents = emission
        }
        m.transparency = transparency
        return m
    }

    private static func windowMat(lit: Bool, glow: CGFloat, tint: UIColor = UIColor(red: 1.0, green: 0.88, blue: 0.52, alpha: 1.0)) -> SCNMaterial {
        let base = lit ? tint : UIColor(red: 0.24, green: 0.34, blue: 0.46, alpha: 1.0)
        return mat(base, roughness: 0.2, metalness: 0.1, emission: lit ? tint.withAlphaComponent(glow) : nil)
    }

    private static func box(w: CGFloat, h: CGFloat, l: CGFloat, chamfer: CGFloat = 0.015, material: SCNMaterial, at pos: SCNVector3) -> SCNNode {
        let g = SCNBox(width: w, height: h, length: l, chamferRadius: chamfer)
        g.materials = [material]
        let n = SCNNode(geometry: g)
        n.position = pos
        return n
    }

    private static func cyl(r: CGFloat, h: CGFloat, material: SCNMaterial, at pos: SCNVector3, segments: Int = 16) -> SCNNode {
        let g = SCNCylinder(radius: r, height: h)
        g.radialSegmentCount = segments
        g.materials = [material]
        let n = SCNNode(geometry: g)
        n.position = pos
        return n
    }

    private static func cone(topR: CGFloat, botR: CGFloat, h: CGFloat, material: SCNMaterial, at pos: SCNVector3, segments: Int = 16) -> SCNNode {
        let g = SCNCone(topRadius: topR, bottomRadius: botR, height: h)
        g.radialSegmentCount = segments
        g.materials = [material]
        let n = SCNNode(geometry: g)
        n.position = pos
        return n
    }

    // MARK: - Gift Box & Ruins

    private static func populateGiftBox(into root: SCNNode, id: UUID) {
        let container = SCNNode()
        let gold = mat(UIColor(red: 0.98, green: 0.75, blue: 0.14, alpha: 1.0), roughness: 0.35, metalness: 0.35, emission: UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 0.35))
        let lidColor = mat(UIColor(red: 0.99, green: 0.94, blue: 0.54, alpha: 1.0), roughness: 0.3, metalness: 0.25)
        let ribbon = mat(UIColor(red: 0.96, green: 0.25, blue: 0.37, alpha: 1.0), roughness: 0.4, metalness: 0.1)

        container.addChildNode(box(w: 0.50, h: 0.42, l: 0.50, chamfer: 0.03, material: gold, at: SCNVector3(0, 0.21, 0)))
        container.addChildNode(box(w: 0.56, h: 0.11, l: 0.56, chamfer: 0.025, material: lidColor, at: SCNVector3(0, 0.45, 0)))
        container.addChildNode(box(w: 0.57, h: 0.48, l: 0.11, chamfer: 0.01, material: ribbon, at: SCNVector3(0, 0.26, 0)))
        container.addChildNode(box(w: 0.11, h: 0.48, l: 0.57, chamfer: 0.01, material: ribbon, at: SCNVector3(0, 0.26, 0)))
        container.addChildNode(box(w: 0.16, h: 0.12, l: 0.10, chamfer: 0.03, material: ribbon, at: SCNVector3(-0.09, 0.55, 0)))
        container.addChildNode(box(w: 0.16, h: 0.12, l: 0.10, chamfer: 0.03, material: ribbon, at: SCNVector3(0.09, 0.55, 0)))

        let bobUp = SCNAction.moveBy(x: 0, y: 0.14, z: 0, duration: 0.7)
        bobUp.timingMode = .easeInEaseOut
        let bobDown = bobUp.reversed()
        container.runAction(.repeatForever(.sequence([bobUp, bobDown])))
        container.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 7.0)))
        _ = id
        root.addChildNode(container)
    }

    private static func populateRuins(into root: SCNNode) {
        let dark = mat(UIColor(red: 0.34, green: 0.37, blue: 0.42, alpha: 1.0), roughness: 0.92, metalness: 0.0)
        let ash = mat(UIColor(red: 0.24, green: 0.26, blue: 0.30, alpha: 1.0), roughness: 0.95, metalness: 0.0)
        let ember = mat(UIColor(red: 0.98, green: 0.45, blue: 0.09, alpha: 1.0), roughness: 0.5, emission: UIColor(red: 0.98, green: 0.38, blue: 0.05, alpha: 0.9))
        let flag = mat(UIColor(red: 0.86, green: 0.15, blue: 0.15, alpha: 1.0), roughness: 0.5, emission: UIColor(red: 0.86, green: 0.15, blue: 0.15, alpha: 0.35))

        root.addChildNode(box(w: 0.38, h: 0.16, l: 0.32, chamfer: 0.02, material: dark, at: SCNVector3(-0.10, 0.08, -0.06)))
        root.addChildNode(box(w: 0.28, h: 0.12, l: 0.24, chamfer: 0.02, material: ash, at: SCNVector3(0.16, 0.06, 0.12)))
        root.addChildNode(box(w: 0.22, h: 0.22, l: 0.18, chamfer: 0.02, material: dark, at: SCNVector3(-0.18, 0.11, 0.18)))
        let beam = box(w: 0.14, h: 0.30, l: 0.10, chamfer: 0.015, material: ash, at: SCNVector3(0.06, 0.15, -0.02))
        beam.eulerAngles = SCNVector3(0.28, 0.2, -0.35)
        root.addChildNode(beam)
        root.addChildNode(box(w: 0.16, h: 0.06, l: 0.16, chamfer: 0.015, material: ember, at: SCNVector3(0, 0.03, 0.08)))

        // Warning flag
        root.addChildNode(cyl(r: 0.02, h: 0.48, material: ash, at: SCNVector3(0.22, 0.24, -0.18), segments: 8))
        root.addChildNode(box(w: 0.18, h: 0.11, l: 0.025, chamfer: 0.005, material: flag, at: SCNVector3(0.13, 0.41, -0.18)))

        // Subtle rising smoke emitter
        let smoke = SCNParticleSystem()
        smoke.birthRate = 4.5
        smoke.particleLifeSpan = 2.0
        smoke.particleSize = 0.14
        smoke.particleSizeVariation = 0.06
        smoke.particleVelocity = 0.35
        smoke.particleVelocityVariation = 0.12
        smoke.emittingDirection = SCNVector3(0, 1, 0)
        smoke.spreadingAngle = 22
        smoke.particleColor = UIColor(white: 0.55, alpha: 0.48)
        smoke.blendMode = .alpha
        let emitter = SCNNode()
        emitter.position = SCNVector3(0, 0.20, 0.04)
        emitter.addParticleSystem(smoke)
        root.addChildNode(emitter)
    }

    // MARK: - 10 Procedural 3D Archetypes

    private static func buildLighthouse(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let plinthMat = mat(UIColor(white: 0.72, alpha: 1.0), roughness: 0.85)
        let stripeA = mat(primary, roughness: 0.55)
        let stripeB = mat(secondary, roughness: 0.55)
        let deckMat = mat(UIColor(red: 0.20, green: 0.26, blue: 0.35, alpha: 1.0), roughness: 0.5, metalness: 0.4)
        let lampMat = mat(accent, roughness: 0.2, emission: accent.withAlphaComponent(lit ? 1.0 : 0.35))

        root.addChildNode(cyl(r: 0.34, h: 0.16, material: plinthMat, at: SCNVector3(0, 0.08, 0), segments: 12))
        root.addChildNode(cone(topR: 0.20, botR: 0.24, h: 0.30, material: stripeA, at: SCNVector3(0, 0.31, 0), segments: 14))
        root.addChildNode(cone(topR: 0.17, botR: 0.20, h: 0.26, material: stripeB, at: SCNVector3(0, 0.59, 0), segments: 14))
        root.addChildNode(cone(topR: 0.145, botR: 0.17, h: 0.22, material: stripeA, at: SCNVector3(0, 0.83, 0), segments: 14))
        root.addChildNode(cyl(r: 0.21, h: 0.06, material: deckMat, at: SCNVector3(0, 0.97, 0), segments: 14))
        root.addChildNode(cyl(r: 0.12, h: 0.20, material: lampMat, at: SCNVector3(0, 1.10, 0), segments: 12))
        root.addChildNode(cone(topR: 0.01, botR: 0.18, h: 0.24, material: stripeB, at: SCNVector3(0, 1.32, 0), segments: 14))

        if lit {
            let beamRig = SCNNode()
            beamRig.position = SCNVector3(0, 1.10, 0)
            let beamMat = mat(
                accent.withAlphaComponent(0.22 * glow),
                roughness: 0.1,
                emission: accent.withAlphaComponent(0.32 * glow),
                transparency: 0.16 * glow
            )
            beamMat.isDoubleSided = false
            for dir in [Float(1), Float(-1)] {
                let c = cone(topR: 0.03, botR: 0.24, h: 1.25, material: beamMat, at: SCNVector3(dir * 0.65, 0, 0), segments: 12)
                c.eulerAngles = SCNVector3(0, 0, dir * .pi / 2)
                beamRig.addChildNode(c)
            }
            beamRig.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 6.0)))
            root.addChildNode(beamRig)
        }
    }

    private static func buildWindmill(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let body = mat(primary, roughness: 0.72)
        let roof = mat(secondary, roughness: 0.6)
        let sail = mat(accent, roughness: 0.75)
        let wood = mat(UIColor(red: 0.42, green: 0.27, blue: 0.16, alpha: 1.0), roughness: 0.85)

        root.addChildNode(cone(topR: 0.22, botR: 0.31, h: 0.78, material: body, at: SCNVector3(0, 0.39, 0), segments: 12))
        root.addChildNode(cone(topR: 0.02, botR: 0.26, h: 0.28, material: roof, at: SCNVector3(0, 0.92, 0), segments: 12))
        root.addChildNode(box(w: 0.14, h: 0.22, l: 0.04, chamfer: 0.01, material: wood, at: SCNVector3(0, 0.12, 0.28)))
        root.addChildNode(box(w: 0.12, h: 0.12, l: 0.03, chamfer: 0.01, material: windowMat(lit: lit, glow: glow), at: SCNVector3(0, 0.50, 0.24)))

        let hub = SCNNode()
        hub.position = SCNVector3(0, 0.68, 0.29)
        hub.addChildNode(box(w: 0.10, h: 0.10, l: 0.10, chamfer: 0.02, material: wood, at: SCNVector3(0, 0, 0)))
        for i in 0..<4 {
            let blade = SCNNode()
            blade.eulerAngles = SCNVector3(0, 0, Float(i) * .pi / 2)
            blade.addChildNode(box(w: 0.04, h: 0.42, l: 0.02, chamfer: 0.005, material: wood, at: SCNVector3(0, 0.22, 0.03)))
            blade.addChildNode(box(w: 0.12, h: 0.30, l: 0.015, chamfer: 0.005, material: sail, at: SCNVector3(0.06, 0.26, 0.035)))
            hub.addChildNode(blade)
        }
        hub.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: -.pi * 2, duration: 5.5)))
        root.addChildNode(hub)
    }

    private static func buildSakuraCabin(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let walls = mat(primary, roughness: 0.78)
        let roof = mat(secondary, roughness: 0.62)
        let trunk = mat(UIColor(red: 0.46, green: 0.29, blue: 0.20, alpha: 1.0), roughness: 0.88)
        let blossom = mat(accent, roughness: 0.72)

        root.addChildNode(box(w: 0.48, h: 0.34, l: 0.44, chamfer: 0.02, material: walls, at: SCNVector3(-0.10, 0.17, 0)))
        let roofPrism = SCNPyramid(width: 0.56, height: 0.28, length: 0.52)
        roofPrism.materials = [roof]
        let roofNode = SCNNode(geometry: roofPrism)
        roofNode.position = SCNVector3(-0.10, 0.34, 0)
        root.addChildNode(roofNode)
        root.addChildNode(box(w: 0.15, h: 0.15, l: 0.03, chamfer: 0.01, material: windowMat(lit: lit, glow: glow), at: SCNVector3(-0.10, 0.17, 0.225)))

        // Sakura tree
        root.addChildNode(cyl(r: 0.045, h: 0.34, material: trunk, at: SCNVector3(0.26, 0.17, 0.12), segments: 8))
        let crown1 = SCNSphere(radius: 0.22)
        crown1.materials = [blossom]
        let c1 = SCNNode(geometry: crown1)
        c1.position = SCNVector3(0.26, 0.44, 0.12)
        root.addChildNode(c1)

        let crown2 = SCNSphere(radius: 0.15)
        crown2.materials = [mat(accent.withAlphaComponent(0.95), roughness: 0.68)]
        let c2 = SCNNode(geometry: crown2)
        c2.position = SCNVector3(0.16, 0.50, 0.18)
        root.addChildNode(c2)
    }

    private static func buildObservatory(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let base = mat(UIColor(red: 0.58, green: 0.64, blue: 0.72, alpha: 1.0), roughness: 0.78)
        let wall = mat(primary, roughness: 0.5)
        let domeMat = mat(secondary, roughness: 0.32, metalness: 0.35)
        let brass = mat(accent, roughness: 0.28, metalness: 0.8)

        root.addChildNode(cyl(r: 0.36, h: 0.18, material: base, at: SCNVector3(0, 0.09, 0), segments: 18))
        root.addChildNode(cyl(r: 0.28, h: 0.42, material: wall, at: SCNVector3(0, 0.39, 0), segments: 18))
        root.addChildNode(box(w: 0.13, h: 0.18, l: 0.03, chamfer: 0.01, material: windowMat(lit: lit, glow: glow, tint: UIColor(red: 0.22, green: 0.85, blue: 1.0, alpha: 1.0)), at: SCNVector3(0, 0.36, 0.28)))

        let dome = SCNSphere(radius: 0.29)
        dome.segmentCount = 20
        dome.materials = [domeMat]
        let domeNode = SCNNode(geometry: dome)
        domeNode.position = SCNVector3(0, 0.60, 0)
        root.addChildNode(domeNode)

        let scopeRig = SCNNode()
        scopeRig.position = SCNVector3(0, 0.78, 0)
        let tube = cyl(r: 0.045, h: 0.36, material: brass, at: SCNVector3(0.18, 0.10, 0), segments: 10)
        tube.eulerAngles = SCNVector3(0, 0, -0.95)
        scopeRig.addChildNode(tube)
        scopeRig.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 11.0)))
        root.addChildNode(scopeRig)
    }

    private static func buildRamenStall(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let deck = mat(UIColor(red: 0.44, green: 0.28, blue: 0.18, alpha: 1.0), roughness: 0.85)
        let wood = mat(primary, roughness: 0.78)
        let canopy = mat(secondary, roughness: 0.58)
        let lantern = mat(UIColor(red: 1.0, green: 0.42, blue: 0.34, alpha: 1.0), roughness: 0.3, emission: UIColor(red: 1.0, green: 0.36, blue: 0.28, alpha: lit ? 0.95 : 0.4))
        let signMat = mat(accent, roughness: 0.3, emission: accent.withAlphaComponent(lit ? 0.85 : 0.25))

        root.addChildNode(box(w: 0.70, h: 0.06, l: 0.58, chamfer: 0.015, material: deck, at: SCNVector3(0, 0.03, 0)))
        root.addChildNode(box(w: 0.58, h: 0.42, l: 0.26, chamfer: 0.015, material: wood, at: SCNVector3(0, 0.27, -0.10)))
        root.addChildNode(box(w: 0.58, h: 0.22, l: 0.20, chamfer: 0.015, material: deck, at: SCNVector3(0, 0.17, 0.12)))
        root.addChildNode(box(w: 0.68, h: 0.10, l: 0.56, chamfer: 0.02, material: canopy, at: SCNVector3(0, 0.52, 0.02)))
        root.addChildNode(box(w: 0.32, h: 0.18, l: 0.06, chamfer: 0.015, material: signMat, at: SCNVector3(0, 0.66, 0.10)))
        root.addChildNode(cyl(r: 0.065, h: 0.15, material: lantern, at: SCNVector3(-0.26, 0.40, 0.26), segments: 10))
        root.addChildNode(cyl(r: 0.065, h: 0.15, material: lantern, at: SCNVector3(0.26, 0.40, 0.26), segments: 10))
        _ = glow
    }

    private static func buildFerrisWheel(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let base = mat(UIColor(red: 0.58, green: 0.64, blue: 0.72, alpha: 1.0), roughness: 0.75)
        let frame = mat(primary, roughness: 0.4, metalness: 0.35)
        let wheelMat = mat(secondary, roughness: 0.35, metalness: 0.4, emission: lit ? secondary.withAlphaComponent(0.35 * glow) : nil)

        root.addChildNode(box(w: 0.64, h: 0.08, l: 0.44, chamfer: 0.02, material: base, at: SCNVector3(0, 0.04, 0)))
        root.addChildNode(box(w: 0.07, h: 0.64, l: 0.07, chamfer: 0.01, material: frame, at: SCNVector3(0, 0.36, -0.13)))
        root.addChildNode(box(w: 0.07, h: 0.64, l: 0.07, chamfer: 0.01, material: frame, at: SCNVector3(0, 0.36, 0.13)))

        let rig = SCNNode()
        rig.position = SCNVector3(0, 0.66, 0)
        let ring = SCNTorus(ringRadius: 0.38, pipeRadius: 0.028)
        ring.materials = [wheelMat]
        let ringNode = SCNNode(geometry: ring)
        ringNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
        rig.addChildNode(ringNode)

        let colors: [UIColor] = [
            UIColor(red: 0.96, green: 0.25, blue: 0.37, alpha: 1.0),
            accent,
            UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1.0),
            UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1.0),
            UIColor(red: 0.65, green: 0.55, blue: 0.98, alpha: 1.0),
            UIColor(red: 0.98, green: 0.57, blue: 0.24, alpha: 1.0),
        ]
        for i in 0..<6 {
            let a = Float(i) * (.pi * 2 / 6)
            let cx = cos(a) * 0.38
            let cy = sin(a) * 0.38
            let cMat = mat(colors[i], roughness: 0.35, emission: lit ? colors[i].withAlphaComponent(0.55 * glow) : nil)
            rig.addChildNode(box(w: 0.11, h: 0.11, l: 0.12, chamfer: 0.02, material: cMat, at: SCNVector3(cx, cy, 0)))
        }
        rig.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 10.0)))
        root.addChildNode(rig)
    }

    private static func buildGlassLibrary(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let plinth = mat(UIColor(white: 0.82, alpha: 1.0), roughness: 0.65)
        let core = mat(accent, roughness: 0.3, emission: accent.withAlphaComponent(lit ? 0.85 * glow : 0.35))
        let glass = mat(primary, roughness: 0.08, metalness: 0.15, emission: secondary.withAlphaComponent(lit ? 0.25 : 0.05), transparency: 0.56)

        root.addChildNode(box(w: 0.64, h: 0.10, l: 0.58, chamfer: 0.02, material: plinth, at: SCNVector3(0, 0.05, 0)))
        root.addChildNode(box(w: 0.34, h: 0.54, l: 0.30, chamfer: 0.02, material: core, at: SCNVector3(0, 0.37, 0)))
        root.addChildNode(box(w: 0.52, h: 0.42, l: 0.46, chamfer: 0.03, material: glass, at: SCNVector3(0, 0.31, 0)))
        root.addChildNode(box(w: 0.38, h: 0.26, l: 0.34, chamfer: 0.03, material: glass, at: SCNVector3(0, 0.65, 0)))

        let crystal = SCNBox(width: 0.14, height: 0.14, length: 0.14, chamferRadius: 0.02)
        crystal.materials = [mat(primary, roughness: 0.1, emission: primary.withAlphaComponent(0.7))]
        let cNode = SCNNode(geometry: crystal)
        cNode.position = SCNVector3(0, 0.96, 0)
        cNode.eulerAngles = SCNVector3(0.4, 0.6, 0.4)
        let up = SCNAction.moveBy(x: 0, y: 0.08, z: 0, duration: 1.2)
        up.timingMode = .easeInEaseOut
        cNode.runAction(.repeatForever(.sequence([up, up.reversed()])))
        cNode.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 5.0)))
        root.addChildNode(cNode)
    }

    private static func buildBakery(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let brick = mat(primary, roughness: 0.85)
        let roof = mat(secondary, roughness: 0.72)
        let awning = mat(accent, roughness: 0.65)

        root.addChildNode(box(w: 0.58, h: 0.40, l: 0.48, chamfer: 0.02, material: brick, at: SCNVector3(0, 0.20, 0)))
        let p = SCNPyramid(width: 0.64, height: 0.25, length: 0.56)
        p.materials = [roof]
        let roofNode = SCNNode(geometry: p)
        roofNode.position = SCNVector3(0, 0.40, 0)
        root.addChildNode(roofNode)
        root.addChildNode(box(w: 0.46, h: 0.06, l: 0.14, chamfer: 0.015, material: awning, at: SCNVector3(0, 0.26, 0.28)))
        root.addChildNode(box(w: 0.26, h: 0.14, l: 0.03, chamfer: 0.01, material: windowMat(lit: lit, glow: glow), at: SCNVector3(0, 0.14, 0.245)))
        root.addChildNode(box(w: 0.11, h: 0.34, l: 0.11, chamfer: 0.01, material: roof, at: SCNVector3(0.18, 0.56, -0.10)))
    }

    private static func buildOnsenInn(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let stone = mat(UIColor(red: 0.39, green: 0.45, blue: 0.55, alpha: 1.0), roughness: 0.85)
        let water = mat(accent, roughness: 0.15, emission: accent.withAlphaComponent(lit ? 0.55 * glow : 0.22))
        let wall = mat(primary, roughness: 0.72)
        let roof = mat(secondary, roughness: 0.60)

        root.addChildNode(box(w: 0.64, h: 0.12, l: 0.40, chamfer: 0.02, material: stone, at: SCNVector3(0, 0.06, 0.10)))
        root.addChildNode(box(w: 0.52, h: 0.04, l: 0.28, chamfer: 0.01, material: water, at: SCNVector3(0, 0.11, 0.10)))
        root.addChildNode(box(w: 0.56, h: 0.36, l: 0.28, chamfer: 0.015, material: wall, at: SCNVector3(0, 0.18, -0.16)))
        let p = SCNPyramid(width: 0.68, height: 0.26, length: 0.44)
        p.materials = [roof]
        let roofNode = SCNNode(geometry: p)
        roofNode.position = SCNVector3(0, 0.36, -0.16)
        root.addChildNode(roofNode)
        root.addChildNode(box(w: 0.28, h: 0.16, l: 0.03, chamfer: 0.01, material: windowMat(lit: lit, glow: glow), at: SCNVector3(0, 0.19, -0.015)))
    }

    private static func buildGoldenMonument(into root: SCNNode, primary: UIColor, secondary: UIColor, accent: UIColor, lit: Bool, glow: CGFloat) {
        let marble = mat(primary, roughness: 0.32, metalness: 0.08)
        let gold = mat(secondary, roughness: 0.20, metalness: 0.88, emission: secondary.withAlphaComponent(lit ? 0.45 * glow : 0.22))
        let screen = mat(accent, roughness: 0.12, emission: accent.withAlphaComponent(lit ? 0.95 : 0.45))

        root.addChildNode(box(w: 0.64, h: 0.12, l: 0.64, chamfer: 0.025, material: marble, at: SCNVector3(0, 0.06, 0)))
        root.addChildNode(box(w: 0.44, h: 0.12, l: 0.44, chamfer: 0.02, material: marble, at: SCNVector3(0, 0.18, 0)))

        let obelisk = SCNNode()
        obelisk.position = SCNVector3(0, 0.68, 0)
        obelisk.addChildNode(box(w: 0.26, h: 0.72, l: 0.08, chamfer: 0.025, material: gold, at: SCNVector3(0, 0, 0)))
        obelisk.addChildNode(box(w: 0.19, h: 0.54, l: 0.095, chamfer: 0.015, material: screen, at: SCNVector3(0, 0, 0)))
        let up = SCNAction.moveBy(x: 0, y: 0.06, z: 0, duration: 1.4)
        up.timingMode = .easeInEaseOut
        obelisk.runAction(.repeatForever(.sequence([up, up.reversed()])))
        root.addChildNode(obelisk)

        let orbitRig = SCNNode()
        orbitRig.position = SCNVector3(0, 0.68, 0)
        for i in 0..<3 {
            let a = Float(i) * (.pi * 2 / 3)
            let shard = box(w: 0.08, h: 0.08, l: 0.08, chamfer: 0.015, material: screen, at: SCNVector3(cos(a) * 0.36, 0, sin(a) * 0.36))
            shard.eulerAngles = SCNVector3(0.4, a, 0.4)
            orbitRig.addChildNode(shard)
        }
        orbitRig.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 4.5)))
        root.addChildNode(orbitRig)
    }

    private static func uiColor(_ hex: String) -> UIColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: 1.0)
    }
}
