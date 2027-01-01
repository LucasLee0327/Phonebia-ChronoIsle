import SceneKit
import UIKit

/// 把 `IsleBlueprints` 的藍圖轉成 SceneKit 節點。
/// 顏色走色票貼圖、依光澤分組，一棟建築只需要少量繪製指令。
public enum Isle3DBuildingFactory {
    public static func makeNode(
        for instance: IsleBuildingInstance,
        timeOfDay: ResolvedTimeOfDay
    ) -> SCNNode {
        let root = SCNNode()
        root.name = "building_\(instance.id.uuidString)"

        // 網格一律是沒轉向的樣子，方向交給場景轉節點；四個方向共用同一份
        let model = IsleBlueprints.unturned(instance, time: timeOfDay)
        let key = IsleMiniatureCache.artKey(for: instance, time: timeOfDay)
        root.addChildNode(meshNode(model.fixed, cacheKey: key))
        for (index, part) in model.moving.enumerated() {
            let node = meshNode(part.triangles, cacheKey: "\(key)|\(index)")
            root.addChildNode(animated(node, part: part, loop: model.loopSeconds))
        }
        for outlet in model.smoke {
            root.addChildNode(smokeNode(at: outlet, dark: instance.isRuined))
        }
        if let beacon = model.beacon, timeOfDay.isLit, !instance.isGiftBox, !instance.isRuined {
            root.addChildNode(beaconNode(
                at: beacon,
                color: IslePaint(hex: instance.definition.accentHex),
                strength: timeOfDay.windowGlowStrength
            ))
        }
        return root
    }

    // MARK: - Mesh → SCNGeometry

    /// 同款建築共用網格；切換時段或搬家時不必重新產生頂點。
    private static let meshCache: NSCache<NSString, SCNNode> = {
        let cache = NSCache<NSString, SCNNode>()
        cache.countLimit = 260
        return cache
    }()

    static func isCached(_ key: String) -> Bool { meshCache.object(forKey: key as NSString) != nil }

    /// 顏色集中在一張小色票貼圖，整個模型只依光澤分成少數幾組，25 棟同時在場也不會塞爆繪製指令。
    public static func meshNode(_ triangles: [IsleTriangle], cacheKey: String? = nil) -> SCNNode {
        if let cacheKey, let hit = meshCache.object(forKey: cacheKey as NSString) { return hit.clone() }

        var slots: [IslePaint: Int] = [:]
        var paints: [IslePaint] = []
        var opaque: [IslePaint.Finish: [IsleTriangle]] = [:]
        var clear: [Float: [IsleTriangle]] = [:]
        for t in triangles {
            if slots[t.paint] == nil {
                slots[t.paint] = paints.count
                paints.append(t.paint)
            }
            if t.paint.alpha < 0.999 {
                clear[t.paint.alpha, default: []].append(t)
            } else {
                opaque[t.paint.finish, default: []].append(t)
            }
        }
        let root = SCNNode()
        guard !paints.isEmpty else { return root }
        let swatches = SwatchSheet(paints)

        let order: [IslePaint.Finish] = [.matte, .gloss, .metal]
        let groups = order.compactMap { finish in opaque[finish].map { (finish, $0) } }
        if !groups.isEmpty {
            let geometry = makeGeometry(groups.map(\.1), slots: slots, sheet: swatches)
            geometry.materials = groups.map { material(finish: $0.0, sheet: swatches) }
            root.addChildNode(SCNNode(geometry: geometry))
        }
        for alpha in clear.keys.sorted(by: >) {
            guard let triangles = clear[alpha] else { continue }
            let geometry = makeGeometry([triangles], slots: slots, sheet: swatches)
            let glass = material(finish: triangles[0].paint.finish, sheet: swatches)
            glass.transparency = CGFloat(alpha)
            glass.writesToDepthBuffer = false
            geometry.materials = [glass]
            let node = SCNNode(geometry: geometry)
            // 玻璃與水面不投影，否則會落下實心黑影
            node.castsShadow = false
            node.renderingOrder = 10
            root.addChildNode(node)
        }
        if let cacheKey {
            meshCache.setObject(root, forKey: cacheKey as NSString)
            return root.clone()
        }
        return root
    }

    private struct SwatchSheet {
        static let cell = 4
        let side: Int
        let diffuse: UIImage
        let emission: UIImage

        init(_ paints: [IslePaint]) {
            let side = max(1, Int(Double(paints.count).squareRoot().rounded(.up)))
            self.side = side
            func draw(_ color: (IslePaint) -> UIColor) -> UIImage {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.opaque = true
                format.preferredRange = .standard
                let size = CGSize(width: side * Self.cell, height: side * Self.cell)
                return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
                    for (i, paint) in paints.enumerated() {
                        ctx.cgContext.setFillColor(color(paint).cgColor)
                        ctx.cgContext.fill(CGRect(x: i % side * Self.cell, y: i / side * Self.cell, width: Self.cell, height: Self.cell))
                    }
                }
            }
            diffuse = draw { UIColor(red: CGFloat($0.r), green: CGFloat($0.g), blue: CGFloat($0.b), alpha: 1) }
            emission = draw {
                // 貼圖以 sRGB 解讀，先做 gamma 補償，發光強度才會線性
                let k = CGFloat(pow($0.glow, 1 / 2.2))
                return UIColor(red: CGFloat($0.r) * k, green: CGFloat($0.g) * k, blue: CGFloat($0.b) * k, alpha: 1)
            }
        }

        func coordinate(_ slot: Int) -> CGPoint {
            CGPoint(x: (Double(slot % side) + 0.5) / Double(side), y: (Double(slot / side) + 0.5) / Double(side))
        }
    }

    private static func makeGeometry(_ groups: [[IsleTriangle]], slots: [IslePaint: Int], sheet: SwatchSheet) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var coordinates: [CGPoint] = []
        var elements: [SCNGeometryElement] = []
        for triangles in groups {
            var indices: [Int32] = []
            indices.reserveCapacity(triangles.count * 3)
            for t in triangles {
                let uv = sheet.coordinate(slots[t.paint] ?? 0)
                for (p, n) in [(t.a, t.na), (t.b, t.nb), (t.c, t.nc)] {
                    indices.append(Int32(vertices.count))
                    vertices.append(SCNVector3(p.x, p.y, p.z))
                    normals.append(SCNVector3(n.x, n.y, n.z))
                    coordinates.append(uv)
                }
            }
            elements.append(SCNGeometryElement(indices: indices, primitiveType: .triangles))
        }
        return SCNGeometry(
            sources: [
                SCNGeometrySource(vertices: vertices),
                SCNGeometrySource(normals: normals),
                SCNGeometrySource(textureCoordinates: coordinates),
            ],
            elements: elements
        )
    }

    private static func material(finish: IslePaint.Finish, sheet: SwatchSheet) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = sheet.diffuse
        m.emission.contents = sheet.emission
        for property in [m.diffuse, m.emission] {
            // 色票之間不可互相滲色
            property.magnificationFilter = .nearest
            property.minificationFilter = .nearest
            property.mipFilter = .none
        }
        switch finish {
        case .matte:
            m.roughness.contents = CGFloat(0.78)
            m.metalness.contents = CGFloat(0.0)
        case .gloss:
            m.roughness.contents = CGFloat(0.22)
            m.metalness.contents = CGFloat(0.0)
        case .metal:
            m.roughness.contents = CGFloat(0.34)
            m.metalness.contents = CGFloat(0.45)
        }
        return m
    }

    private static func uiColor(_ paint: IslePaint) -> UIColor {
        UIColor(red: CGFloat(paint.r), green: CGFloat(paint.g), blue: CGFloat(paint.b), alpha: 1)
    }

    // MARK: - Motion & effects

    /// 回傳要掛上場景的節點（車廂會多包一層旋臂）。
    private static func animated(_ node: SCNNode, part: IsleMovingPart, loop: Double) -> SCNNode {
        let pivot = SCNVector3(part.pivot.x, part.pivot.y, part.pivot.z)
        if case .orbitZ(let radius, let start, let symmetry) = part.motion {
            // 旋臂往前轉、車廂等速往回轉，車廂就永遠直立
            let turn = loop * Double(symmetry)
            let arm = SCNNode()
            arm.position = pivot
            arm.eulerAngles = SCNVector3(0, 0, start)
            node.position = SCNVector3(radius, 0, 0)
            node.eulerAngles = SCNVector3(0, 0, -start)
            arm.addChildNode(node)
            arm.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: .pi * 2, duration: turn)))
            node.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: -.pi * 2, duration: turn)))
            return arm
        }
        node.position = pivot
        if case .sway(let angle) = part.motion { node.eulerAngles = SCNVector3(0, -angle, 0) }
        node.runAction(.repeatForever(action(for: part.motion, loop: loop)))
        return node
    }

    private static func action(for motion: IsleMotion, loop: Double) -> SCNAction {
        switch motion {
        case .spinY(let symmetry), .orbitZ(_, _, let symmetry):
            return .rotateBy(x: 0, y: .pi * 2, z: 0, duration: loop * Double(symmetry))
        case .spinZ(let symmetry):
            return .rotateBy(x: 0, y: 0, z: .pi * 2, duration: loop * Double(symmetry))
        case .sway(let angle):
            let there = SCNAction.rotateBy(x: 0, y: CGFloat(angle * 2), z: 0, duration: loop / 2)
            there.timingMode = .easeInEaseOut
            let back = SCNAction.rotateBy(x: 0, y: -CGFloat(angle * 2), z: 0, duration: loop / 2)
            back.timingMode = .easeInEaseOut
            return .sequence([there, back])
        case .bob(let height):
            let up = SCNAction.moveBy(x: 0, y: CGFloat(height), z: 0, duration: loop / 2)
            up.timingMode = .easeInEaseOut
            let down = SCNAction.moveBy(x: 0, y: -CGFloat(height), z: 0, duration: loop / 2)
            down.timingMode = .easeInEaseOut
            return .sequence([up, down])
        }
    }

    /// 柔邊圓點；沒有貼圖的粒子會被畫成一顆顆方塊。
    static let softDotImage: UIImage = {
        let size = CGSize(width: 64, height: 64)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [
                UIColor(white: 1, alpha: 1).cgColor,
                UIColor(white: 1, alpha: 0.55).cgColor,
                UIColor(white: 1, alpha: 0).cgColor,
            ] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.4, 1]) else { return }
            let center = CGPoint(x: 32, y: 32)
            ctx.cgContext.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: 32, options: [])
        }
    }()

    private static func smokeNode(at outlet: V3, dark: Bool) -> SCNNode {
        let smoke = SCNParticleSystem()
        smoke.particleImage = softDotImage
        smoke.birthRate = dark ? 5 : 2.6
        smoke.particleLifeSpan = 2.2
        smoke.particleSize = dark ? 0.12 : 0.075
        smoke.particleSizeVariation = 0.04
        smoke.particleVelocity = 0.24
        smoke.particleVelocityVariation = 0.08
        smoke.emittingDirection = SCNVector3(0.12, 1, 0)
        smoke.spreadingAngle = 14
        smoke.particleColor = dark ? UIColor(white: 0.42, alpha: 0.5) : UIColor(white: 1, alpha: 0.4)
        smoke.blendMode = .alpha
        let node = SCNNode()
        node.position = SCNVector3(outlet.x, outlet.y, outlet.z)
        node.addParticleSystem(smoke)
        return node
    }

    /// 裝飾節點用這個名字；點擊判定會略過，燈塔光束才不會攔走其他建築的點擊。
    static let decorationName = "decor"

    private static func beamGradient(_ color: IslePaint, strength: CGFloat) -> UIImage {
        let size = CGSize(width: 4, height: 64)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            for row in 0..<64 {
                let k = strength * pow(1 - CGFloat(row) / 63, 1.4)
                UIColor(red: CGFloat(color.r) * k, green: CGFloat(color.g) * k, blue: CGFloat(color.b) * k, alpha: 1).setFill()
                context.fill(CGRect(x: 0, y: row, width: 4, height: 1))
            }
        }
    }

    private static func beaconNode(at origin: V3, color: IslePaint, strength: CGFloat) -> SCNNode {
        let rig = SCNNode()
        rig.name = decorationName
        rig.position = SCNVector3(origin.x, origin.y, origin.z)
        let material = SCNMaterial()
        material.lightingModel = .constant
        // 疊加混色不看透明度，所以把強度直接乘進顏色；越遠越暗，末端才不會像一塊實心的板子
        material.diffuse.contents = beamGradient(color, strength: 0.34 * strength)
        material.blendMode = .add
        material.writesToDepthBuffer = false
        let hidden = SCNMaterial()
        hidden.colorBufferWriteMask = []
        hidden.writesToDepthBuffer = false
        for side in [Float(1), Float(-1)] {
            let beam = SCNCone(topRadius: 0.04, bottomRadius: 0.22, height: 1.3)
            beam.radialSegmentCount = 16
            beam.materials = [material, hidden, hidden]
            let node = SCNNode(geometry: beam)
            node.position = SCNVector3(side * 0.72, 0, 0)
            node.eulerAngles = SCNVector3(0, 0, side * .pi / 2)
            node.castsShadow = false
            node.renderingOrder = 20
            rig.addChildNode(node)
        }
        rig.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 7)))
        return rig
    }
}
