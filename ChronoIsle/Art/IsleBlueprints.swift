import Foundation

/// 每一種建築造型只在這裡雕一次，3D 浮空島與 2.5D 海島共用同一份藍圖。
public enum IsleBlueprints {
    public static func model(for instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> IsleModel {
        unturned(instance, time: time).turned(instance.turn)
    }

    /// 還沒轉向的模型；3D 把整個節點轉過去就好，四個方向共用同一份網格。
    static func unturned(_ instance: IsleBuildingInstance, time: ResolvedTimeOfDay) -> IsleModel {
        if instance.isGiftBox { return giftBox(instance.footprint, time: time) }
        if instance.isRuined { return ruins(of: instance.definition, time: time) }
        return model(for: instance.definition, time: time)
    }

    public static func model(for def: IsleBuildingDefinition, time: ResolvedTimeOfDay) -> IsleModel {
        sculpted(def, time).withoutFlicker()
    }

    private static func sculpted(_ def: IsleBuildingDefinition, _ time: ResolvedTimeOfDay) -> IsleModel {
        let c = Palette(def: def, time: time)
        if let art = IsleSeriesArt.byKey[def.key] {
            let s = IsleSculptor(origin: def.footprint.center)
            art.sculpt(s, c)
            return s.model
        }
        let s = IsleSculptor()
        switch def.archetype ?? .sakuraCabin {
        case .lighthouse: lighthouse(s, c)
        case .windmill: windmill(s, c)
        case .sakuraCabin: sakuraCabin(s, c)
        case .observatory: observatory(s, c)
        case .ramenStall: ramenStall(s, c)
        case .ferrisWheel: ferrisWheel(s, c)
        case .glassLibrary: glassLibrary(s, c)
        case .bakery: bakery(s, c)
        case .onsenInn: onsenInn(s, c)
        case .goldenMonument: goldenMonument(s, c)
        case .townhouses: townhouses(s, c)
        case .campTent: campTent(s, c)
        case .mushroomHouse: mushroomHouse(s, c)
        case .koiGarden: koiGarden(s, c)
        case .treehouse: treehouse(s, c)
        case .shrine: shrine(s, c)
        case .tram: tram(s, c)
        case .clockTower: clockTower(s, c)
        case .hotAirBalloon: hotAirBalloon(s, c)
        case .carousel: carousel(s, c)
        case .pagoda: pagoda(s, c)
        case .castle: castle(s, c)
        case .rocket: rocket(s, c)
        case .snowGlobe: snowGlobe(s, c)
        case .sailingShip: sailingShip(s, c)
        }
        return s.model
    }

    // MARK: - Palette

    struct Palette {
        let main: IslePaint
        let second: IslePaint
        var accent: IslePaint
        /// 依時段亮起的窗戶。
        var window: IslePaint
        let lantern: IslePaint
        /// 夜裡發光的程度（白天約 0.1）。
        let glow: Float

        let wood = IslePaint(0.52, 0.35, 0.22)
        let darkWood = IslePaint(0.36, 0.24, 0.17)
        let stone = IslePaint(0.70, 0.72, 0.75)
        let darkStone = IslePaint(0.46, 0.50, 0.57)
        let white = IslePaint(0.97, 0.96, 0.93)
        let iron = IslePaint(0.20, 0.25, 0.33, finish: .metal)
        let gold = IslePaint(0.98, 0.78, 0.25, finish: .metal)
        let leaf = IslePaint(0.36, 0.64, 0.38)
        let darkLeaf = IslePaint(0.24, 0.50, 0.34)
        let grass = IslePaint(0.47, 0.72, 0.42)

        init(def: IsleBuildingDefinition, time: ResolvedTimeOfDay) {
            self.init(main: def.primaryHex, second: def.secondaryHex, accent: def.accentHex, time: time)
        }

        init(main: String, second: String, accent: String, time: ResolvedTimeOfDay) {
            self.main = IslePaint(hex: main)
            self.second = IslePaint(hex: second)
            self.accent = IslePaint(hex: accent)
            glow = Float(time.windowGlowStrength)
            window = time.isLit
                ? IslePaint(1.0, 0.84, 0.48, glow: 0.45 + 0.55 * glow)
                : IslePaint(0.42, 0.60, 0.72, finish: .gloss)
            lantern = IslePaint(1.0, 0.46, 0.32, glow: time.isLit ? 0.9 : 0.25)
        }

        /// 同一套配色換一個點綴色（花、旗幟）。
        func tinted(_ paint: IslePaint) -> Palette {
            var copy = self
            copy.accent = paint
            return copy
        }

        func lit(_ paint: IslePaint, day: Float = 0.12) -> IslePaint { paint.glowing(max(day, glow)) }
    }

    // MARK: - Shared details

    /// 正面（+z）的窗：外框、玻璃、十字窗櫺。
    private static func windowFront(_ s: IsleSculptor, _ c: Palette, _ w: Float, _ h: Float, _ x: Float, _ y: Float, _ z: Float, frame: IslePaint? = nil) {
        let f = frame ?? c.white
        s.box(w + 0.03, h + 0.03, 0.016, x, y - 0.015, z, f, bevel: 0.003)
        s.box(w, h, 0.016, x, y, z + 0.006, c.window, bevel: 0)
        s.box(0.010, h, 0.018, x, y, z + 0.009, f, bevel: 0)
        s.box(w, 0.010, 0.018, x, y + h * 0.5, z + 0.009, f, bevel: 0)
        s.box(w + 0.05, 0.014, 0.034, x, y - 0.026, z + 0.012, f, bevel: 0.002)
    }

    /// 右側（+x）的窗。
    private static func windowSide(_ s: IsleSculptor, _ c: Palette, _ w: Float, _ h: Float, _ x: Float, _ y: Float, _ z: Float, frame: IslePaint? = nil) {
        s.at(x, 0, z, yaw: .pi / 2) { windowFront(s, c, w, h, 0, y, 0, frame: frame) }
    }

    private static func door(_ s: IsleSculptor, _ c: Palette, _ w: Float, _ h: Float, _ x: Float, _ y: Float, _ z: Float, _ paint: IslePaint) {
        s.box(w + 0.03, h + 0.018, 0.018, x, y, z, paint.shade(-0.35), bevel: 0.002)
        s.box(w, h, 0.022, x, y, z + 0.005, paint, bevel: 0.002)
        s.ball(0.009, x + w * 0.32, y + h * 0.48, z + 0.022, c.gold, seg: 6)
        s.box(w + 0.06, 0.022, 0.06, x, y, z + 0.036, c.stone, bevel: 0.004)
    }

    private static func bush(_ s: IsleSculptor, _ c: Palette, _ r: Float, _ x: Float, _ z: Float, flower: IslePaint? = nil) {
        s.ball(r, x, r * 0.55, z, c.leaf, seg: 9)
        s.ball(r * 0.72, x + r * 0.7, r * 0.42, z + r * 0.25, c.darkLeaf, seg: 8)
        guard let flower else { return }
        for (dx, dy, dz) in [(Float(0.1), Float(1.35), Float(0.5)), (-0.5, 1.0, 0.65), (0.6, 0.85, 0.75)] {
            s.ball(r * 0.17, x + dx * r, dy * r, z + dz * r, flower, seg: 6)
        }
    }

    private static func lamp(_ s: IsleSculptor, _ c: Palette, _ x: Float, _ z: Float, h: Float = 0.24) {
        s.cyl(0.010, h, x, 0, z, c.iron, seg: 6)
        s.ball(0.026, x, h + 0.018, z, c.lit(IslePaint(1, 0.88, 0.55), day: 0.3), seg: 8)
        s.cone(0.032, 0.004, 0.018, x, h + 0.036, z, c.iron, seg: 8)
    }

    private static func flag(_ s: IsleSculptor, _ x: Float, _ y: Float, _ z: Float, _ pole: IslePaint, _ cloth: IslePaint, h: Float = 0.14) {
        s.cyl(0.007, h, x, y, z, pole, seg: 6)
        s.box(0.10, 0.055, 0.008, x + 0.055, y + h - 0.06, z, cloth, bevel: 0)
    }

    private static func fluffyTree(_ s: IsleSculptor, _ c: Palette, _ x: Float, _ z: Float, _ size: Float, _ crown: IslePaint) {
        s.cone(0.05 * size, 0.032 * size, 0.34 * size, x, 0, z, c.wood, seg: 8)
        s.rod(V3(x, 0.24 * size, z), V3(x + 0.10 * size, 0.38 * size, z + 0.05 * size), 0.016 * size, c.wood)
        s.ball(0.19 * size, x, 0.47 * size, z, crown, sy: 0.88, seg: 12)
        s.ball(0.14 * size, x + 0.13 * size, 0.42 * size, z + 0.06 * size, crown.shade(-0.08), seg: 10)
        s.ball(0.13 * size, x - 0.12 * size, 0.43 * size, z + 0.07 * size, crown.shade(0.10), seg: 10)
        s.ball(0.12 * size, x + 0.03 * size, 0.60 * size, z + 0.02 * size, crown.shade(0.22), seg: 10)
    }

    // MARK: - Gift & ruins

    /// 禮盒佔的格子和裡面的建築一樣多：大禮盒四周有木棧板和小盒子，看得出這次是大傢伙。
    static func giftBox(_ footprint: IsleFootprint, time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor(origin: footprint.center)
        let c = Palette(main: "#FBBF24", second: "#F43F5E", accent: "#FEF08A", time: time)
        s.setLoop(1.6)
        s.moving(.bob(height: 0.09), 0, 0.04, 0) {
            let paper = c.main.glowing(0.18), ribbon = c.second.finished(.gloss)
            s.box(0.48, 0.34, 0.48, 0, 0, 0, paper, bevel: 0.02)
            s.box(0.54, 0.10, 0.54, 0, 0.34, 0, c.main.shade(0.25).glowing(0.2), bevel: 0.02)
            s.box(0.10, 0.345, 0.488, 0, 0, 0, ribbon, bevel: 0)
            s.box(0.488, 0.345, 0.10, 0, 0, 0, ribbon, bevel: 0)
            s.box(0.11, 0.105, 0.55, 0, 0.34, 0, ribbon, bevel: 0.004)
            s.box(0.55, 0.105, 0.11, 0, 0.34, 0, ribbon, bevel: 0.004)
            s.at(-0.08, 0.50, 0, roll: 0.45) { s.ring(0.065, 0.024, 0, 0, 0, ribbon, seg: 14) }
            s.at(0.08, 0.50, 0, roll: -0.45) { s.ring(0.065, 0.024, 0, 0, 0, ribbon, seg: 14) }
            s.ball(0.042, 0, 0.475, 0, ribbon.shade(0.15), seg: 10)
        }
        guard footprint != .single else { return s.model }
        let wood = IslePaint(0.80, 0.62, 0.43), wraps = ["#60A5FA", "#34D399", "#F472B6", "#A78BFA"].map { IslePaint(hex: $0) }
        for (index, cell) in footprint.cells.enumerated() {
            let x = Float(cell.x) - footprint.center.x, z = Float(cell.y) - footprint.center.z
            for plank in 0..<4 {
                s.box(0.90, 0.030, 0.19, x, 0, z + (Float(plank) - 1.5) * 0.222, wood.shade(plank % 2 == 0 ? 0.05 : -0.05), bevel: 0.006)
            }
            // 中央那格留給大禮盒
            guard abs(x) + abs(z) > 0.6 || footprint == .corner && index > 0 else { continue }
            let wrap = wraps[index % wraps.count].glowing(0.12), bow = IslePaint(hex: "#FEF3C7")
            s.at(x + 0.02, 0.031, z - 0.02, yaw: Float(index) * 0.5 + 0.2) {
                s.box(0.26, 0.20, 0.26, 0, 0, 0, wrap, bevel: 0.012)
                s.box(0.052, 0.206, 0.268, 0, 0, 0, bow, bevel: 0)
                s.box(0.268, 0.206, 0.052, 0, 0, 0, bow, bevel: 0)
                s.ball(0.032, 0, 0.222, 0, bow, seg: 8)
            }
        }
        return s.model
    }

    /// 廢墟保留原建築的牆色與屋頂色碎塊，看得出來是哪一棟倒了。
    static func ruins(of def: IsleBuildingDefinition, time: ResolvedTimeOfDay) -> IsleModel {
        let s = IsleSculptor()
        let c = Palette(def: def, time: time)
        for (index, cell) in def.footprint.cells.enumerated() {
            // 每格倒的樣子不同，才不像複製貼上
            s.at(Float(cell.x), 0, Float(cell.y), yaw: Float(index) * .pi / 2) { rubble(s, c) }
        }
        s.smoke(0, 0.18, 0.02)
        if let last = def.footprint.cells.last, def.footprint != .single { s.smoke(Float(last.x), 0.18, Float(last.y)) }
        return s.model
    }

    private static func rubble(_ s: IsleSculptor, _ c: Palette) {
        let wall = c.main.shade(-0.38), roof = c.second.shade(-0.35)
        let ash = IslePaint(0.27, 0.28, 0.32), ember = IslePaint(1.0, 0.42, 0.10, glow: 0.85)
        s.cone(0.42, 0.36, 0.03, 0, 0, 0, ash, seg: 14)
        s.box(0.10, 0.34, 0.08, -0.24, 0.02, -0.20, wall)
        s.box(0.30, 0.18, 0.08, -0.08, 0.02, -0.22, wall)
        s.box(0.08, 0.24, 0.26, -0.27, 0.02, -0.06, wall)
        s.at(0.14, 0.02, -0.04, yaw: 0.5, roll: 0.32) { s.box(0.30, 0.05, 0.26, 0, 0.06, 0, roof) }
        s.at(-0.08, 0.02, 0.12, yaw: -0.4, pitch: 0.5) { s.box(0.24, 0.045, 0.18, 0, 0.05, 0, roof.shade(-0.15)) }
        s.at(0.02, 0.02, 0.0, yaw: 0.7, roll: -0.95) { s.box(0.05, 0.42, 0.05, 0, 0, 0, c.darkWood) }
        for (x, z, r) in [(Float(0.27), Float(0.20), Float(0.07)), (0.16, 0.28, 0.05), (-0.26, 0.24, 0.06), (0.02, 0.30, 0.04), (0.30, -0.18, 0.06)] {
            s.at(x, 0.01, z, yaw: x * 9) { s.box(r * 1.7, r, r * 1.4, 0, 0, 0, z > 0.22 ? wall : ash.shade(0.12)) }
        }
        s.ball(0.055, 0.06, 0.05, 0.12, ember, seg: 7)
        s.ball(0.035, -0.14, 0.05, 0.02, ember, seg: 6)
        s.cyl(0.010, 0.42, 0.26, 0, -0.02, c.darkWood, seg: 6)
        s.gable(0.17, 0.0, 0.0, 0.26, 0.30, -0.02, ember)
        s.box(0.15, 0.10, 0.012, 0.185, 0.31, -0.02, IslePaint(0.90, 0.24, 0.20, glow: 0.3), bevel: 0)
    }

    // MARK: - Original ten

    private static func lighthouse(_ s: IsleSculptor, _ c: Palette) {
        s.cone(0.38, 0.33, 0.08, 0, 0, 0, c.darkStone, seg: 11)
        for (x, z, r) in [(Float(0.30), Float(0.20), Float(0.09)), (-0.26, 0.28, 0.08), (0.34, -0.10, 0.07), (0.10, 0.36, 0.06)] {
            s.ball(r, x, 0.03, z, c.stone.shade(-0.12), sy: 0.7, seg: 7)
        }
        s.cone(0.25, 0.235, 0.05, 0, 0.08, 0, c.stone)
        let bands: [(Float, Float, Float, IslePaint)] = [
            (0.215, 0.193, 0.18, c.main), (0.193, 0.171, 0.18, c.second),
            (0.171, 0.149, 0.18, c.main), (0.149, 0.130, 0.16, c.second),
        ]
        var y: Float = 0.13
        for (bottom, top, h, paint) in bands {
            s.cone(bottom, top, h, 0, y, 0, paint, seg: 22)
            y += h
        }
        door(s, c, 0.09, 0.15, 0, 0.13, 0.205, c.darkWood)
        windowFront(s, c, 0.05, 0.07, 0, 0.44, 0.166)
        windowSide(s, c, 0.05, 0.07, 0.184, 0.30, 0)
        windowSide(s, c, 0.05, 0.07, 0.146, 0.64, 0)
        s.cone(0.135, 0.19, 0.035, 0, y, 0, c.iron)
        s.cyl(0.19, 0.016, 0, y + 0.035, 0, c.iron)
        s.ring(0.182, 0.007, 0, y + 0.115, 0, c.white, flat: true)
        for i in 0..<10 {
            let a = Float(i) / 10 * 2 * .pi
            s.cyl(0.006, 0.07, cos(a) * 0.182, y + 0.045, sin(a) * 0.182, c.white, seg: 5)
        }
        s.cyl(0.088, 0.14, 0, y + 0.05, 0, c.lit(c.accent, day: 0.55), seg: 14)
        for i in 0..<6 {
            let a = Float(i) / 6 * 2 * .pi
            s.cyl(0.007, 0.14, cos(a) * 0.092, y + 0.05, sin(a) * 0.092, c.iron, seg: 5)
        }
        s.cone(0.135, 0.02, 0.13, 0, y + 0.19, 0, c.second, seg: 20)
        s.ball(0.024, 0, y + 0.335, 0, c.gold, seg: 8)
        s.beacon(0, y + 0.12, 0)
    }

    private static func windmill(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(1.6)
        s.cone(0.34, 0.31, 0.10, 0, 0, 0, c.stone.shade(-0.08), seg: 12)
        s.cone(0.28, 0.205, 0.62, 0, 0.10, 0, c.main, seg: 20)
        s.ring(0.232, 0.014, 0, 0.50, 0, c.wood, flat: true)
        s.cone(0.25, 0.225, 0.04, 0, 0.71, 0, c.second.shade(-0.2), seg: 20)
        s.cone(0.235, 0.13, 0.14, 0, 0.75, 0, c.second, seg: 20)
        s.cone(0.13, 0.015, 0.14, 0, 0.89, 0, c.second.shade(0.08), seg: 20)
        s.ball(0.022, 0, 1.045, 0, c.gold, seg: 8)
        door(s, c, 0.11, 0.17, 0, 0.10, 0.262, c.wood)
        windowFront(s, c, 0.07, 0.08, 0, 0.36, 0.236)
        windowSide(s, c, 0.07, 0.08, 0.244, 0.32, 0)
        s.box(0.10, 0.08, 0.10, 0.30, 0, 0.24, IslePaint(0.86, 0.74, 0.50), bevel: 0.02)
        s.box(0.08, 0.07, 0.08, 0.33, 0.08, 0.23, IslePaint(0.90, 0.80, 0.58), bevel: 0.02)
        bush(s, c, 0.07, -0.30, 0.20)
        s.rod(V3(0, 0.72, 0.16), V3(0, 0.72, 0.32), 0.022, c.darkWood, seg: 8)
        s.moving(.spinZ(symmetry: 4), 0, 0.72, 0.33) {
            s.ball(0.042, 0, 0, 0, c.darkWood, sz: 0.7, seg: 10)
            for i in 0..<4 {
                s.at(0, 0, 0, roll: Float(i) * .pi / 2) {
                    s.box(0.022, 0.43, 0.016, 0, 0.02, 0, c.darkWood, bevel: 0.002)
                    s.box(0.105, 0.31, 0.008, 0.062, 0.12, 0.002, c.accent, bevel: 0)
                    for j in 0..<4 { s.box(0.112, 0.009, 0.016, 0.06, 0.13 + Float(j) * 0.093, 0.004, c.wood, bevel: 0) }
                    s.box(0.009, 0.31, 0.016, 0.115, 0.12, 0.004, c.wood, bevel: 0)
                }
            }
        }
    }

    private static func sakuraCabin(_ s: IsleSculptor, _ c: Palette) {
        s.box(0.56, 0.05, 0.50, -0.09, 0, -0.04, c.stone)
        s.box(0.46, 0.27, 0.38, -0.10, 0.05, -0.06, c.main)
        for x in [Float(-0.33), 0.13] {
            for z in [Float(-0.25), 0.13] { s.box(0.035, 0.27, 0.035, x, 0.05, z, c.wood, bevel: 0.004) }
        }
        s.gable(0.58, 0.25, 0.54, -0.10, 0.32, -0.06, c.second, wall: c.main.shade(-0.06))
        s.box(0.60, 0.03, 0.05, -0.10, 0.553, -0.06, c.second.shade(-0.2), bevel: 0.008)
        for i in 0..<5 {
            let x = -0.34 + Float(i) * 0.12
            s.rod(V3(x, 0.325, 0.215), V3(x, 0.555, -0.045), 0.007, c.second.shade(0.16), seg: 5)
        }
        door(s, c, 0.10, 0.18, -0.21, 0.05, 0.132, c.wood)
        windowFront(s, c, 0.11, 0.09, 0.02, 0.14, 0.132)
        windowSide(s, c, 0.12, 0.09, 0.132, 0.14, -0.08)
        s.box(0.07, 0.17, 0.07, -0.24, 0.42, -0.17, c.stone.shade(-0.15))
        fluffyTree(s, c, 0.26, 0.17, 1.02, c.accent)
        for (x, z) in [(Float(0.14), Float(0.33)), (0.34, 0.36), (0.05, 0.28), (0.40, 0.05), (-0.06, 0.38), (0.24, 0.40)] {
            s.cyl(0.018, 0.006, x, 0, z, c.accent.shade(0.15), seg: 6)
        }
        for i in 0..<3 { s.cyl(0.045, 0.012, -0.21, 0, 0.24 + Float(i) * 0.085, c.stone, seg: 9) }
    }

    private static func observatory(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(9)
        s.cone(0.39, 0.36, 0.07, 0, 0, 0, c.darkStone, seg: 24)
        s.cone(0.33, 0.32, 0.05, 0, 0.07, 0, c.stone, seg: 24)
        s.cyl(0.27, 0.36, 0, 0.12, 0, c.main, seg: 24)
        for i in 0..<8 {
            let a = (Float(i) + 0.5) / 8 * 2 * .pi
            s.box(0.04, 0.36, 0.04, cos(a) * 0.268, 0.12, sin(a) * 0.268, c.white, bevel: 0.006)
        }
        s.cyl(0.30, 0.045, 0, 0.48, 0, c.white, seg: 24)
        s.ring(0.285, 0.016, 0, 0.535, 0, c.accent.finished(.metal), flat: true)
        door(s, c, 0.11, 0.20, 0, 0.12, 0.262, c.darkWood)
        s.at(0, 0, 0, yaw: .pi / 4) { windowFront(s, c, 0.09, 0.13, 0, 0.24, 0.262) }
        s.at(0, 0, 0, yaw: .pi / 2) { windowFront(s, c, 0.09, 0.13, 0, 0.24, 0.262) }
        s.at(0, 0, 0, yaw: -.pi / 4) { windowFront(s, c, 0.09, 0.13, 0, 0.24, 0.262) }
        s.moving(.sway(angle: 0.9), 0, 0.53, 0) {
            s.ball(0.275, 0, 0, 0, c.second.finished(.gloss), from: 0.5, to: 1, seg: 24)
            s.at(0, 0, 0, pitch: 0.75) {
                s.box(0.12, 0.045, 0.20, 0, 0.245, 0, IslePaint(0.10, 0.14, 0.24), bevel: 0.004)
                s.cyl(0.044, 0.30, 0, 0.14, 0, c.accent.finished(.metal), seg: 14)
                s.cyl(0.056, 0.05, 0, 0.42, 0, c.accent.shade(-0.2).finished(.metal), seg: 14)
                s.cyl(0.044, 0.006, 0, 0.468, 0, c.lit(IslePaint(0.60, 0.88, 1.0), day: 0.4), seg: 14)
            }
            for i in 0..<4 {
                let a = Float(i) / 4 * 2 * .pi + .pi / 4
                for j in 1..<6 {
                    let p0 = Float(j) / 6 * .pi / 2, p1 = Float(j + 1) / 6 * .pi / 2
                    s.rod(
                        V3(cos(a) * cos(p0), sin(p0), sin(a) * cos(p0)) * 0.277,
                        V3(cos(a) * cos(p1), sin(p1), sin(a) * cos(p1)) * 0.277,
                        0.006, c.second.shade(0.35), seg: 5
                    )
                }
            }
        }
        lamp(s, c, 0.30, 0.30, h: 0.2)
        lamp(s, c, -0.30, 0.30, h: 0.2)
    }

    private static func ramenStall(_ s: IsleSculptor, _ c: Palette) {
        s.box(0.72, 0.05, 0.62, 0, 0, 0, c.darkWood)
        for i in 0..<6 { s.box(0.115, 0.012, 0.61, -0.30 + Float(i) * 0.12, 0.05, 0, c.wood.shade(i % 2 == 0 ? 0.05 : -0.05), bevel: 0.003) }
        s.box(0.60, 0.42, 0.05, 0, 0.06, -0.24, c.main)
        s.box(0.05, 0.42, 0.26, 0.275, 0.06, -0.12, c.main.shade(-0.08))
        s.box(0.05, 0.42, 0.26, -0.275, 0.06, -0.12, c.main.shade(-0.08))
        s.box(0.60, 0.19, 0.10, 0, 0.06, 0.05, c.main.shade(0.05))
        s.box(0.66, 0.025, 0.17, 0, 0.25, 0.065, c.wood.shade(0.25))
        s.box(0.50, 0.03, 0.02, 0, 0.42, -0.205, c.lit(IslePaint(1, 0.85, 0.55), day: 0.2), bevel: 0)
        for x in [Float(-0.18), 0.02, 0.20] {
            s.cone(0.026, 0.042, 0.034, x, 0.275, 0.07, c.white, seg: 10)
            s.cyl(0.036, 0.004, x, 0.306, 0.07, IslePaint(0.93, 0.62, 0.28), seg: 10)
        }
        for x in [Float(-0.31), 0.31] { s.cyl(0.016, 0.44, x, 0.06, 0.24, c.darkWood, seg: 7) }
        for x in [Float(-0.18), 0.0, 0.18] {
            s.cyl(0.010, 0.10, x, 0.06, 0.21, c.iron, seg: 6)
            s.cyl(0.045, 0.022, x, 0.16, 0.21, c.second, seg: 10)
        }
        s.at(0, 0.50, 0.02, pitch: 0.16) {
            s.box(0.76, 0.03, 0.62, 0, 0, 0, c.second.shade(-0.2))
            for i in 0..<8 {
                s.box(0.0951, 0.034, 0.625, -0.3325 + Float(i) * 0.095, 0.006, 0, i % 2 == 0 ? c.second : c.white, bevel: 0)
            }
        }
        for i in 0..<5 { s.box(0.115, 0.10, 0.008, -0.248 + Float(i) * 0.124, 0.36, 0.285, i % 2 == 0 ? c.second : c.white, bevel: 0) }
        for x in [Float(-0.13), 0.13] { s.box(0.022, 0.10, 0.022, x, 0.50, 0.10, c.darkWood, bevel: 0) }
        s.box(0.36, 0.13, 0.035, 0, 0.585, 0.10, c.darkWood)
        s.box(0.32, 0.095, 0.04, 0, 0.602, 0.104, c.lit(c.accent, day: 0.35), bevel: 0)
        for x in [Float(-0.09), 0.0, 0.09] { s.box(0.045, 0.055, 0.032, x, 0.622, 0.113, c.second.shade(-0.2), bevel: 0) }
        for x in [Float(-0.36), 0.36] {
            s.ball(0.052, x, 0.37, 0.28, c.lantern, sy: 1.25, seg: 12)
            s.cyl(0.024, 0.014, x, 0.428, 0.28, c.darkWood, seg: 8)
            s.cyl(0.024, 0.014, x, 0.298, 0.28, c.darkWood, seg: 8)
        }
        s.smoke(0.02, 0.34, 0.08)
    }

    private static func ferrisWheel(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(5)
        let steel = c.main.finished(.metal), rim = c.lit(c.second, day: 0.1)
        s.box(0.72, 0.05, 0.50, 0, 0, 0, c.darkStone)
        s.box(0.64, 0.03, 0.42, 0, 0.05, 0, c.stone)
        s.box(0.15, 0.13, 0.11, -0.25, 0.08, 0.13, c.second)
        s.hip(0.18, 0.06, 0.14, -0.25, 0.21, 0.13, c.accent)
        s.box(0.08, 0.05, 0.008, -0.25, 0.12, 0.188, c.window, bevel: 0)
        let hub: Float = 0.66
        for z in [Float(-0.12), 0.12] {
            s.rod(V3(-0.20, 0.08, z * 1.5), V3(0, hub, z), 0.021, steel, seg: 8)
            s.rod(V3(0.20, 0.08, z * 1.5), V3(0, hub, z), 0.021, steel, seg: 8)
            s.rod(V3(-0.105, 0.36, z * 1.25), V3(0.105, 0.36, z * 1.25), 0.012, steel)
        }
        s.rod(V3(0, hub, -0.15), V3(0, hub, 0.15), 0.032, c.accent.finished(.metal), seg: 10)
        let cabins = ["#F43F5E", "#FACC15", "#38BDF8"].map { c.lit(IslePaint(hex: $0), day: 0.08) }
        s.moving(.spinZ(symmetry: 2), 0, hub, 0) {
            for z in [Float(-0.055), 0.055] {
                s.ring(0.40, 0.014, 0, 0, z, rim, seg: 36)
                s.ring(0.20, 0.008, 0, 0, z, steel, seg: 24)
            }
            for i in 0..<12 {
                let a = Float(i) / 12 * 2 * .pi
                let outer = V3(cos(a) * 0.40, sin(a) * 0.40, 0)
                s.rod(V3(0, 0, 0), outer, 0.006, steel, seg: 4)
                if i % 2 == 0 { s.rod(outer + V3(0, 0, -0.06), outer + V3(0, 0, 0.06), 0.010, steel, seg: 5) }
                s.ball(0.013, outer.x * 1.045, outer.y * 1.045, 0.06, c.lit(IslePaint(1, 0.93, 0.7), day: 0.4), seg: 5)
            }
        }
        for i in 0..<6 {
            s.moving(.orbitZ(radius: 0.40, start: Float(i) / 6 * 2 * .pi, symmetry: 2), 0, hub, 0) {
                s.box(0.105, 0.085, 0.10, 0, -0.075, 0, cabins[i % 3], bevel: 0.016)
                s.box(0.112, 0.022, 0.107, 0, 0.008, 0, cabins[i % 3].shade(-0.2), bevel: 0.006)
                s.box(0.075, 0.035, 0.106, 0, -0.04, 0, c.window, bevel: 0)
            }
        }
    }

    private static func glassLibrary(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(4)
        let glass = c.main.faded(0.34).finished(.gloss), frame = c.second.shade(0.25)
        s.box(0.76, 0.06, 0.66, 0, 0, 0, c.stone)
        s.box(0.68, 0.04, 0.58, 0, 0.06, 0, c.white)
        s.box(0.20, 0.03, 0.10, 0, 0.03, 0.36, c.white)
        // 兩層書架與暖光
        let books = ["#E76F51", "#2A9D8F", "#E9C46A", "#F4A261", "#457B9D", "#D1495B"].map { IslePaint(hex: $0).glowing(0.15 + 0.3 * c.glow) }
        for level in 0..<2 {
            let y = 0.10 + Float(level) * 0.20
            s.box(0.46, 0.02, 0.32, 0, y, 0, c.wood, bevel: 0.002)
            for i in 0..<10 {
                let h = 0.10 + 0.05 * Float((i * 7 + level * 3) % 5) / 5
                s.box(0.036, h, 0.05, -0.19 + Float(i) * 0.042, y + 0.02, 0.13, books[(i + level) % 6], bevel: 0)
                s.box(0.05, h, 0.026, 0.20, y + 0.02, 0.09 - Float(i) * 0.026, books[(i * 5 + level) % 6], bevel: 0)
            }
            s.box(0.38, 0.15, 0.20, -0.02, y + 0.02, -0.01, c.lit(c.accent, day: 0.35), bevel: 0)
        }
        s.box(0.60, 0.42, 0.50, 0, 0.10, 0, glass, bevel: 0)
        s.box(0.63, 0.022, 0.53, 0, 0.52, 0, frame, bevel: 0.003)
        for x in [Float(-0.30), -0.10, 0.10, 0.30] { s.box(0.016, 0.43, 0.016, x, 0.10, 0.25, frame, bevel: 0) }
        for z in [Float(-0.25), -0.083, 0.083] { s.box(0.016, 0.43, 0.016, 0.30, 0.10, z, frame, bevel: 0) }
        s.box(0.61, 0.012, 0.014, 0, 0.31, 0.25, frame, bevel: 0)
        s.box(0.014, 0.012, 0.51, 0.30, 0.31, 0, frame, bevel: 0)
        s.hip(0.60, 0.20, 0.50, 0, 0.54, 0, glass, topW: 0.40, topD: 0.40)
        for (sx, sz) in [(Float(-1), Float(1)), (1, 1), (1, -1)] {
            s.rod(V3(sx * 0.30, 0.54, sz * 0.25), V3(sx * 0.12, 0.74, sz * 0.10), 0.009, frame, seg: 5)
        }
        s.box(0.26, 0.022, 0.22, 0, 0.735, 0, frame, bevel: 0.003)
        s.moving(.bob(height: 0.06), 0, 0.88, 0) {
            s.hip(0.13, 0.11, 0.13, 0, 0, 0, c.main.glowing(0.6))
            s.at(0, 0, 0, pitch: .pi) { s.hip(0.13, 0.09, 0.13, 0, 0, 0, c.main.shade(-0.1).glowing(0.6)) }
        }
        bush(s, c, 0.06, -0.33, 0.29)
        bush(s, c, 0.055, 0.33, 0.29, flower: c.accent)
    }

    private static func bakery(_ s: IsleSculptor, _ c: Palette) {
        s.box(0.68, 0.04, 0.60, 0, 0, 0.01, c.stone)
        s.box(0.58, 0.34, 0.44, 0, 0.04, -0.04, c.main)
        for (x, y) in [(Float(-0.24), Float(0.30)), (-0.10, 0.33), (0.12, 0.31), (0.24, 0.27), (0.26, 0.12), (-0.26, 0.10)] {
            s.box(0.055, 0.02, 0.008, x, y, 0.181, c.main.shade(-0.18), bevel: 0)
        }
        for (z, y) in [(Float(-0.18), Float(0.30)), (0.10, 0.32), (-0.02, 0.10), (0.12, 0.13)] {
            s.box(0.008, 0.02, 0.055, 0.291, y, z, c.main.shade(-0.18), bevel: 0)
        }
        s.box(0.63, 0.03, 0.49, 0, 0.38, -0.04, c.white)
        s.gable(0.64, 0.24, 0.52, 0, 0.41, -0.04, c.second, wall: c.main)
        s.box(0.66, 0.03, 0.05, 0, 0.632, -0.04, c.second.shade(-0.25))
        for i in 0..<6 {
            let x = -0.27 + Float(i) * 0.108
            s.rod(V3(x, 0.415, 0.222), V3(x, 0.64, -0.02), 0.007, c.second.shade(0.14), seg: 5)
        }
        // 閣樓老虎窗
        s.box(0.15, 0.13, 0.16, 0, 0.45, 0.13, c.main.shade(0.08))
        s.gable(0.19, 0.08, 0.20, 0, 0.58, 0.13, c.second.shade(-0.08), wall: c.main, alongZ: true)
        s.box(0.075, 0.065, 0.012, 0, 0.485, 0.213, c.window, bevel: 0)
        door(s, c, 0.11, 0.21, 0.17, 0.04, 0.184, c.wood)
        s.box(0.28, 0.17, 0.02, -0.09, 0.08, 0.184, c.white, bevel: 0.004)
        s.box(0.25, 0.14, 0.022, -0.09, 0.095, 0.188, c.window, bevel: 0)
        for x in [Float(-0.17), -0.10, -0.02] { s.ball(0.024, x, 0.115, 0.205, IslePaint(0.88, 0.60, 0.30), sx: 1.3, sy: 0.7, seg: 8) }
        s.at(-0.02, 0.27, 0.18, pitch: 0.55) {
            for i in 0..<7 { s.box(0.071, 0.014, 0.16, -0.213 + Float(i) * 0.071, 0, 0.07, i % 2 == 0 ? c.accent : c.second, bevel: 0) }
        }
        windowSide(s, c, 0.11, 0.12, 0.293, 0.15, -0.05)
        s.box(0.10, 0.32, 0.10, 0.19, 0.46, -0.16, c.main.shade(-0.12))
        s.box(0.13, 0.03, 0.13, 0.19, 0.78, -0.16, c.stone)
        s.smoke(0.19, 0.84, -0.16)
        s.box(0.12, 0.06, 0.06, -0.24, 0.04, 0.27, c.wood)
        s.ball(0.035, -0.27, 0.115, 0.27, c.leaf, seg: 7)
        s.ball(0.032, -0.21, 0.115, 0.27, IslePaint(0.95, 0.45, 0.50), seg: 7)
        s.box(0.014, 0.10, 0.014, 0.33, 0.27, 0.20, c.iron, bevel: 0)
        s.ball(0.05, 0.335, 0.25, 0.22, IslePaint(0.88, 0.60, 0.30), sx: 0.4, seg: 9)
    }

    private static func onsenInn(_ s: IsleSculptor, _ c: Palette) {
        let water = c.accent.faded(0.82).glowing(0.25 + 0.4 * c.glow).finished(.gloss)
        s.box(0.76, 0.05, 0.74, 0, 0, 0, c.darkStone.shade(0.1))
        s.box(0.60, 0.05, 0.26, 0, 0.05, -0.20, c.wood)
        s.box(0.54, 0.25, 0.22, 0, 0.10, -0.21, c.main)
        for x in [Float(-0.26), -0.09, 0.09, 0.26] { s.box(0.03, 0.25, 0.03, x, 0.10, -0.10, c.darkWood, bevel: 0.003) }
        for x in [Float(-0.175), 0.0, 0.175] {
            s.box(0.13, 0.19, 0.010, x, 0.11, -0.098, c.window, bevel: 0)
            s.box(0.008, 0.19, 0.014, x, 0.11, -0.096, c.darkWood, bevel: 0)
            s.box(0.13, 0.008, 0.014, x, 0.20, -0.096, c.darkWood, bevel: 0)
        }
        windowSide(s, c, 0.10, 0.10, 0.272, 0.18, -0.21, frame: c.darkWood)
        s.eaves(0.76, 0.17, 0.42, 0, 0.35, -0.20, c.second, topW: 0.42, topD: 0.06)
        s.box(0.36, 0.14, 0.14, 0, 0.49, -0.21, c.main.shade(-0.05))
        s.box(0.26, 0.06, 0.010, 0, 0.53, -0.138, c.window, bevel: 0)
        s.eaves(0.50, 0.13, 0.27, 0, 0.63, -0.21, c.second.shade(-0.06), topW: 0.40, topD: 0.05)
        // 露天池
        s.cyl(0.26, 0.055, 0.02, 0.045, 0.15, c.darkStone, seg: 18)
        s.cyl(0.225, 0.008, 0.02, 0.097, 0.15, water, seg: 18)
        for i in 0..<11 {
            let a = Float(i) / 11 * 2 * .pi
            s.ball(0.044 + 0.012 * Float(i % 3), 0.02 + cos(a) * 0.255, 0.08, 0.15 + sin(a) * 0.235, c.stone.shade(Float(i % 3) * -0.12), sy: 0.75, seg: 7)
        }
        s.ball(0.022, -0.04, 0.115, 0.18, IslePaint(1, 0.80, 0.35), seg: 7)
        for x in [Float(-0.31), 0.31] {
            s.box(0.05, 0.02, 0.05, x, 0.05, 0.02, c.stone)
            s.box(0.045, 0.06, 0.045, x, 0.07, 0.02, c.lantern, bevel: 0.004)
            s.hip(0.07, 0.03, 0.07, x, 0.13, 0.02, c.darkStone)
        }
        for (x, h) in [(Float(-0.34), Float(0.34)), (-0.31, 0.42), (-0.355, 0.26)] {
            s.cyl(0.010, h, x, 0.05, 0.30, c.leaf, seg: 6)
            s.ball(0.035, x + 0.02, h + 0.04, 0.30, c.darkLeaf, sx: 1.5, sy: 0.5, seg: 6)
        }
        s.smoke(0.02, 0.12, 0.15)
    }

    private static func goldenMonument(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(3.2)
        let gold = c.second.finished(.metal).glowing(0.12 + 0.18 * c.glow)
        let screen = c.lit(c.accent, day: 0.5)
        s.box(0.74, 0.06, 0.74, 0, 0, 0, c.main.shade(-0.14))
        s.box(0.60, 0.07, 0.60, 0, 0.06, 0, c.main)
        s.hip(0.46, 0.12, 0.46, 0, 0.13, 0, c.main.shade(0.12), topW: 0.72, topD: 0.72)
        s.box(0.35, 0.025, 0.35, 0, 0.25, 0, gold)
        for (x, z) in [(Float(-0.30), Float(0.30)), (0.30, 0.30), (0.30, -0.30), (-0.30, -0.30)] {
            s.cyl(0.032, 0.14, x, 0.06, z, c.main, seg: 10)
            s.ball(0.034, x, 0.225, z, c.lit(c.accent, day: 0.4), seg: 9)
        }
        s.box(0.20, 0.05, 0.012, 0, 0.165, 0.222, gold, bevel: 0.003)
        s.moving(.bob(height: 0.05), 0, 0.34, 0) {
            s.box(0.28, 0.60, 0.07, 0, 0, 0, gold, bevel: 0.024)
            s.box(0.235, 0.50, 0.076, 0, 0.055, 0, screen, bevel: 0)
            s.cyl(0.02, 0.004, 0, 0.026, 0.036, gold, seg: 10)
            for i in 0..<9 {
                s.box(0.045, 0.045, 0.08, -0.07 + Float(i % 3) * 0.07, 0.14 + Float(i / 3) * 0.085, 0, gold.shade(-0.1), bevel: 0.008)
            }
            s.box(0.16, 0.06, 0.08, 0, 0.42, 0, gold.shade(-0.1), bevel: 0)
        }
        s.moving(.spinY(symmetry: 4), 0, 0.64, 0) {
            for i in 0..<4 {
                let a = Float(i) / 4 * 2 * .pi
                let y = i % 2 == 0 ? Float(0) : Float(0)
                s.at(cos(a) * 0.36, y, sin(a) * 0.36, yaw: -a) {
                    s.hip(0.055, 0.06, 0.055, 0, 0, 0, screen)
                    s.at(0, 0, 0, pitch: .pi) { s.hip(0.055, 0.06, 0.055, 0, 0, 0, screen.shade(-0.1)) }
                }
            }
        }
    }

    // MARK: - New fifteen

    private static func townhouses(_ s: IsleSculptor, _ c: Palette) {
        s.box(0.82, 0.04, 0.62, 0, 0, 0.02, c.stone)
        let houses: [(Float, Float, IslePaint, IslePaint)] = [
            (-0.265, 0.50, c.main, c.second.shade(-0.15)),
            (0.0, 0.62, c.second, c.main.shade(-0.25)),
            (0.265, 0.44, c.accent, c.second.shade(-0.3)),
        ]
        for (i, house) in houses.enumerated() {
            let (x, h, wall, roof) = house
            s.box(0.255, h, 0.42, x, 0.04, -0.05, wall)
            s.gable(0.275, 0.17, 0.47, x, 0.04 + h, -0.05, roof, wall: wall.shade(0.12), alongZ: true)
            s.box(0.275, 0.022, 0.03, x, 0.04 + h - 0.01, 0.168, c.white, bevel: 0.003)
            s.cyl(0.032, 0.014, x, 0.04 + h + 0.055, 0.165, c.window, seg: 10)
            let floors = i == 1 ? 3 : 2
            for f in 1..<floors {
                let y = 0.04 + Float(f) * 0.185 + 0.02
                windowFront(s, c, 0.055, 0.09, x - 0.06, y, 0.164)
                windowFront(s, c, 0.055, 0.09, x + 0.06, y, 0.164)
                s.box(0.19, 0.03, 0.03, x, y - 0.05, 0.178, c.wood, bevel: 0.003)
                for j in 0..<4 {
                    s.ball(0.018, x - 0.07 + Float(j) * 0.047, y - 0.012, 0.182, j % 2 == 0 ? c.leaf : IslePaint(0.96, 0.48, 0.52), seg: 6)
                }
            }
            door(s, c, 0.075, 0.14, x - 0.055, 0.04, 0.166, i == 1 ? c.accent.shade(-0.1) : c.wood)
            windowFront(s, c, 0.065, 0.075, x + 0.055, 0.085, 0.164)
        }
        // 右側屋的側牆
        windowSide(s, c, 0.07, 0.09, 0.394, 0.12, -0.12)
        windowSide(s, c, 0.07, 0.09, 0.394, 0.12, 0.04)
        windowSide(s, c, 0.07, 0.09, 0.394, 0.29, -0.04)
        s.box(0.06, 0.13, 0.06, 0.0, 0.76, -0.17, c.stone.shade(-0.25))
        s.smoke(0, 0.90, -0.17)
        lamp(s, c, -0.13, 0.29, h: 0.23)
        lamp(s, c, 0.14, 0.29, h: 0.23)
    }

    private static func campTent(_ s: IsleSculptor, _ c: Palette) {
        s.cone(0.42, 0.40, 0.02, 0, 0, 0, c.grass, seg: 16)
        // 帳篷本體（開口朝正面）
        let w: Float = 0.24, h: Float = 0.42, back: Float = -0.36, front: Float = 0.06
        let ox: Float = -0.08
        let apexB = V3(ox, h, back), apexF = V3(ox, h, front)
        for i in 0..<4 {
            let t0 = Float(i) / 4, t1 = Float(i + 1) / 4
            let z0 = back + (front - back) * t0, z1 = back + (front - back) * t1
            let paint = i % 2 == 0 ? c.main : c.second
            s.polygon([V3(ox - w, 0.02, z0), V3(ox - w, 0.02, z1), V3(ox, h, z1), V3(ox, h, z0)], paint)
            s.polygon([V3(ox + w, 0.02, z1), V3(ox + w, 0.02, z0), V3(ox, h, z0), V3(ox, h, z1)], paint)
        }
        s.polygon([V3(ox + w, 0.02, back), V3(ox - w, 0.02, back), apexB], c.second)
        let inside = c.lit(IslePaint(1.0, 0.80, 0.45), day: 0.25)
        s.polygon([V3(ox - w * 0.96, 0.02, front - 0.02), V3(ox + w * 0.96, 0.02, front - 0.02), V3(ox, h * 0.96, front - 0.02)], inside)
        s.polygon([V3(ox - w, 0.02, front), V3(ox - w * 0.42, 0.02, front + 0.07), apexF], c.main.shade(0.12))
        s.polygon([V3(ox + w * 0.42, 0.02, front + 0.07), V3(ox + w, 0.02, front), apexF], c.main.shade(0.12))
        s.rod(apexB + V3(0, 0.02, -0.02), apexF + V3(0, 0.02, 0.05), 0.012, c.wood)
        for x in [ox - w - 0.09, ox + w + 0.09] {
            s.rod(V3(x, 0.02, front - 0.1), V3(ox, h, front - 0.1), 0.004, c.white, seg: 4)
            s.cyl(0.010, 0.04, x, 0.01, front - 0.1, c.darkWood, seg: 5)
        }
        // 營火
        for i in 0..<7 {
            let a = Float(i) / 7 * 2 * .pi
            s.ball(0.026, 0.20 + cos(a) * 0.075, 0.03, 0.24 + sin(a) * 0.075, c.stone.shade(-0.2), seg: 6)
        }
        s.at(0.20, 0.035, 0.24, yaw: 0.6, roll: 1.35) { s.cyl(0.014, 0.13, 0, -0.065, 0, c.darkWood, seg: 6) }
        s.at(0.20, 0.035, 0.24, yaw: 2.2, roll: 1.35) { s.cyl(0.014, 0.13, 0, -0.065, 0, c.wood, seg: 6) }
        s.cone(0.040, 0, 0.13, 0.20, 0.035, 0.24, IslePaint(1.0, 0.48, 0.12, glow: 1), seg: 8)
        s.cone(0.022, 0, 0.09, 0.205, 0.04, 0.258, IslePaint(1.0, 0.86, 0.35, glow: 1), seg: 7)
        s.at(-0.02, 0.055, 0.34, yaw: 0.35) {
            s.rod(V3(-0.11, 0, 0), V3(0.11, 0, 0), 0.038, c.wood, seg: 9)
            s.rod(V3(0.108, 0, 0), V3(0.114, 0, 0), 0.032, c.wood.shade(0.45), seg: 9)
        }
        // 兩棵小雲杉
        for (x, z, k) in [(Float(0.29), Float(-0.22), Float(1.0)), (0.34, 0.00, 0.72)] {
            s.cyl(0.020 * k, 0.09 * k, x, 0.01, z, c.wood, seg: 6)
            for j in 0..<3 {
                let f = Float(j)
                s.cone((0.125 - f * 0.03) * k, 0.012, 0.17 * k, x, (0.08 + f * 0.105) * k, z, c.darkLeaf.shade(f * 0.10), seg: 10)
            }
        }
        s.smoke(0.20, 0.18, 0.24)
    }

    private static func mushroomHouse(_ s: IsleSculptor, _ c: Palette) {
        s.cone(0.20, 0.25, 0.14, 0, 0, 0, c.main, seg: 20)
        s.cone(0.25, 0.17, 0.26, 0, 0.14, 0, c.main, seg: 20)
        s.cone(0.18, 0.31, 0.05, 0, 0.36, 0, c.main.shade(-0.14), seg: 24)
        s.ball(0.385, 0, 0.41, 0, c.second, sy: 0.92, from: 0.5, to: 1, seg: 24)
        s.cone(0.31, 0.385, 0.012, 0, 0.398, 0, c.second.shade(-0.25), seg: 24)
        let spots: [(Float, Float, Float)] = [
            (0.4, 0.55, 0.062), (1.6, 0.42, 0.070), (2.7, 0.62, 0.050), (1.0, 0.98, 0.058),
            (2.2, 1.08, 0.040), (0.05, 1.12, 0.036), (3.6, 0.5, 0.06), (5.4, 0.6, 0.06), (1.35, 0.13, 0.034), (0.75, 0.20, 0.036),
        ]
        for (a, phi, r) in spots {
            let p = V3(cos(a) * cos(phi), sin(phi) * 0.92, sin(a) * cos(phi)) * 0.382
            s.at(p.x, 0.41 + p.y, p.z, yaw: .pi / 2 - a, pitch: .pi / 2 - phi) { s.ball(r, 0, 0, 0, c.white, sy: 0.24, seg: 10) }
        }
        door(s, c, 0.11, 0.18, 0, 0.0, 0.232, c.wood)
        s.at(0, 0, 0, yaw: Float.pi / 2.3) {
            s.cyl(0.001, 0.001, 0, 0, 0, c.white, seg: 3)
            s.at(0, 0.235, 0.212, pitch: .pi / 2) {
                s.cyl(0.052, 0.022, 0, 0, 0, c.wood, seg: 14)
                s.cyl(0.040, 0.026, 0, 0, 0, c.window, seg: 14)
            }
        }
        s.at(0, 0, 0, yaw: -Float.pi / 3.6) {
            s.at(0, 0.235, 0.212, pitch: .pi / 2) {
                s.cyl(0.045, 0.022, 0, 0, 0, c.wood, seg: 14)
                s.cyl(0.034, 0.026, 0, 0, 0, c.window, seg: 14)
            }
        }
        s.cyl(0.032, 0.15, 0.17, 0.66, -0.12, c.stone.shade(-0.1), seg: 10)
        s.cone(0.05, 0.01, 0.045, 0.17, 0.80, -0.12, c.second.shade(-0.2), seg: 10)
        s.smoke(0.17, 0.86, -0.12)
        for (x, z, k) in [(Float(0.33), Float(0.17), Float(1.0)), (0.39, 0.06, 0.65), (-0.33, 0.20, 0.8)] {
            s.cone(0.026 * k, 0.018 * k, 0.09 * k, x, 0, z, c.main, seg: 8)
            s.ball(0.062 * k, x, 0.085 * k, z, c.accent.shade(-0.12), sy: 0.8, from: 0.5, to: 1, seg: 12)
        }
        for i in 0..<3 { s.cyl(0.042, 0.012, Float(i % 2) * 0.03, 0, 0.30 + Float(i) * 0.075, c.stone, seg: 9) }
    }

    private static func koiGarden(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(7)
        s.cone(0.45, 0.43, 0.035, 0, 0, 0, c.grass, seg: 20)
        s.cyl(0.355, 0.012, 0, 0.032, 0.02, c.stone.shade(-0.25), seg: 24)
        s.cyl(0.335, 0.014, 0, 0.034, 0.02, c.main.shade(-0.15).glowing(0.1 + 0.2 * c.glow).finished(.gloss), seg: 24)
        for i in 0..<15 where i != 3 && i != 11 {
            let a = Float(i) / 15 * 2 * .pi
            s.ball(0.038 + 0.014 * Float(i * 5 % 3), cos(a) * 0.365, 0.045, 0.02 + sin(a) * 0.365, c.stone.shade(Float(i % 3) * -0.13), sy: 0.7, seg: 7)
        }
        // 兩尾錦鯉繞池
        s.moving(.spinY(symmetry: 2), 0, 0.058, 0.02) {
            for i in 0..<2 {
                s.at(0, 0, 0, yaw: Float(i) * .pi) {
                    s.ball(0.034, 0.22, 0, 0, i == 0 ? c.accent : c.white, sx: 0.62, sy: 0.36, sz: 1.7, seg: 9)
                    s.ball(0.020, 0.222, 0.006, -0.012, i == 0 ? c.white : c.second, sx: 0.8, sy: 0.5, seg: 7)
                    s.polygon([V3(0.22, 0.004, 0.045), V3(0.195, 0.004, 0.09), V3(0.245, 0.004, 0.09)], c.accent.shade(-0.1))
                }
            }
        }
        // 拱橋
        let steps = 11
        func arch(_ t: Float) -> V3 {
            let a = (t - 0.5) * 2
            return V3(a * 0.40, 0.045 + 0.17 * (1 - a * a), 0)
        }
        for i in 0..<steps {
            let p = arch(Float(i) / Float(steps)), q = arch(Float(i + 1) / Float(steps))
            let mid = (p + q) / 2
            s.at(mid.x, mid.y, -0.04, roll: atan2(q.y - p.y, q.x - p.x)) {
                s.box(0.076, 0.020, 0.17, 0, 0, 0, i % 2 == 0 ? c.second : c.second.shade(0.08), bevel: 0.003)
            }
            for z in [Float(-0.12), 0.04] {
                s.rod(p + V3(0, 0.085, z), q + V3(0, 0.085, z), 0.010, c.second.shade(-0.12), seg: 6)
                if i % 2 == 0 { s.rod(p + V3(0, 0, z), p + V3(0, 0.095, z), 0.010, c.second.shade(-0.12), seg: 6) }
            }
        }
        for x in [Float(-0.40), 0.40] {
            for z in [Float(-0.12), 0.04] {
                s.cyl(0.015, 0.15, x, 0.02, z, c.second.shade(-0.12), seg: 7)
                s.ball(0.019, x, 0.18, z, c.gold, seg: 7)
            }
        }
        for (x, z, r) in [(Float(-0.12), Float(0.22), Float(0.045)), (-0.04, 0.27, 0.035), (0.20, 0.17, 0.040)] {
            s.cyl(r, 0.006, x, 0.05, z, c.leaf, seg: 10)
        }
        s.ball(0.022, -0.12, 0.068, 0.22, IslePaint(0.98, 0.66, 0.78), seg: 7)
        // 石燈籠
        s.cyl(0.035, 0.02, 0.27, 0.035, 0.30, c.stone, seg: 8)
        s.cyl(0.018, 0.10, 0.27, 0.05, 0.30, c.stone, seg: 7)
        s.box(0.06, 0.05, 0.06, 0.27, 0.15, 0.30, c.lit(IslePaint(1, 0.82, 0.48), day: 0.25), bevel: 0.004)
        s.hip(0.105, 0.05, 0.105, 0.27, 0.20, 0.30, c.stone.shade(-0.12))
        // 迎客松
        s.rod(V3(-0.27, 0.02, -0.27), V3(-0.22, 0.22, -0.25), 0.026, c.wood)
        s.rod(V3(-0.22, 0.22, -0.25), V3(-0.30, 0.38, -0.24), 0.020, c.wood)
        for (x, y, z, r) in [(Float(-0.17), Float(0.27), Float(-0.23), Float(0.11)), (-0.32, 0.42, -0.24, 0.13), (-0.36, 0.28, -0.20, 0.08)] {
            s.ball(r, x, y, z, c.darkLeaf.shade(y * 0.3), sy: 0.42, seg: 11)
        }
        bush(s, c, 0.05, 0.31, -0.24, flower: IslePaint(0.98, 0.62, 0.74))
    }

    private static func treehouse(_ s: IsleSculptor, _ c: Palette) {
        let bark = IslePaint(0.50, 0.35, 0.23)
        s.cone(0.16, 0.10, 0.44, 0, 0, -0.04, bark, seg: 12)
        for (x, z) in [(Float(0.20), Float(0.06)), (-0.18, 0.08), (0.05, 0.18), (0.10, -0.22), (-0.16, -0.16)] {
            s.rod(V3(x, 0.0, z), V3(x * 0.3, 0.16, z * 0.3 - 0.03), 0.034, bark, seg: 7)
        }
        s.rod(V3(0, 0.36, -0.06), V3(-0.27, 0.72, -0.12), 0.045, bark, seg: 8)
        s.rod(V3(0, 0.36, -0.08), V3(0.25, 0.76, -0.24), 0.045, bark, seg: 8)
        s.rod(V3(0, 0.40, -0.08), V3(0, 0.86, -0.26), 0.05, bark, seg: 8)
        // 樹冠
        for (x, y, z, r, k) in [
            (Float(-0.27), Float(0.78), Float(-0.16), Float(0.19), Float(0)), (0.25, 0.82, -0.26, 0.20, -0.06), (0.0, 0.98, -0.24, 0.23, 0.10),
            (-0.15, 0.92, -0.30, 0.17, -0.04), (0.17, 1.00, -0.16, 0.14, 0.16), (-0.13, 1.02, -0.12, 0.13, 0.20), (0.34, 0.70, -0.12, 0.11, 0.06),
        ] {
            s.ball(r, x, y, z, c.second.shade(k), sy: 0.86, seg: 12)
        }
        // 平台與小屋
        s.box(0.58, 0.035, 0.44, 0, 0.42, 0.06, c.wood.shade(0.1))
        for i in 0..<5 { s.box(0.57, 0.008, 0.075, 0, 0.455, -0.115 + Float(i) * 0.087, c.wood.shade(i % 2 == 0 ? 0.25 : 0.14), bevel: 0) }
        for (x, z) in [(Float(-0.25), Float(0.25)), (0.25, 0.25)] { s.rod(V3(x, 0.42, z), V3(x * 0.3, 0.20, 0.02), 0.016, c.darkWood) }
        s.box(0.32, 0.24, 0.24, -0.03, 0.46, -0.02, c.main)
        for i in 0..<4 { s.box(0.324, 0.006, 0.244, -0.03, 0.50 + Float(i) * 0.05, -0.02, c.main.shade(-0.2), bevel: 0) }
        s.gable(0.40, 0.17, 0.32, -0.03, 0.70, -0.02, c.accent.shade(-0.18), wall: c.main.shade(0.1), alongZ: true)
        door(s, c, 0.085, 0.16, -0.10, 0.46, 0.105, c.darkWood)
        windowFront(s, c, 0.075, 0.075, 0.05, 0.54, 0.104)
        windowSide(s, c, 0.09, 0.08, 0.133, 0.54, -0.02)
        // 欄杆
        for x in stride(from: Float(-0.27), through: 0.271, by: 0.09) where abs(x + 0.09) > 0.02 {
            s.cyl(0.008, 0.10, x, 0.455, 0.265, c.wood, seg: 5)
        }
        s.rod(V3(-0.27, 0.555, 0.265), V3(-0.14, 0.555, 0.265), 0.010, c.wood)
        s.rod(V3(-0.04, 0.555, 0.265), V3(0.27, 0.555, 0.265), 0.010, c.wood)
        for z in stride(from: Float(-0.12), through: 0.24, by: 0.09) { s.cyl(0.008, 0.10, 0.275, 0.455, z, c.wood, seg: 5) }
        s.rod(V3(0.275, 0.555, -0.14), V3(0.275, 0.555, 0.265), 0.010, c.wood)
        // 梯子
        for x in [Float(-0.135), -0.045] { s.rod(V3(x, 0, 0.40), V3(x, 0.47, 0.275), 0.010, c.wood.shade(0.2)) }
        for i in 1..<7 {
            let t = Float(i) / 7
            s.rod(V3(-0.135, 0.47 * t, 0.40 - 0.125 * t), V3(-0.045, 0.47 * t, 0.40 - 0.125 * t), 0.008, c.wood.shade(0.2), seg: 5)
        }
        // 串燈與輪胎鞦韆
        s.bulbs(V3(-0.225, 0.695, 0.135), V3(0.165, 0.695, 0.135), 7, [c.lit(c.accent, day: 0.45)], sag: 0.06)
        s.rod(V3(0.30, 0.70, -0.02), V3(0.33, 0.20, 0.06), 0.005, c.white, seg: 4)
        s.ring(0.05, 0.018, 0.333, 0.155, 0.06, IslePaint(0.18, 0.19, 0.22), seg: 14)
    }

    private static func shrine(_ s: IsleSculptor, _ c: Palette) {
        let red = c.second, black = IslePaint(0.18, 0.18, 0.22)
        s.box(0.80, 0.035, 0.80, 0, 0, 0, c.stone.shade(0.05))
        for i in 0..<5 { s.box(0.20, 0.014, 0.12, 0, 0.035, 0.32 - Float(i) * 0.135, c.stone.shade(i % 2 == 0 ? 0.35 : 0.22), bevel: 0.004) }
        // 本殿
        s.box(0.46, 0.09, 0.32, 0, 0.035, -0.20, c.stone.shade(-0.1))
        for i in 0..<3 { s.box(0.18, 0.03 * Float(3 - i), 0.035, 0, 0.035, -0.025 + Float(i) * 0.034, c.stone.shade(0.1), bevel: 0.003) }
        s.box(0.36, 0.20, 0.22, 0, 0.125, -0.21, c.main)
        for x in [Float(-0.18), -0.075, 0.075, 0.18] { s.cyl(0.015, 0.21, x, 0.125, -0.085, red, seg: 8) }
        s.box(0.13, 0.15, 0.012, 0, 0.13, -0.098, c.window, bevel: 0)
        s.box(0.008, 0.15, 0.016, 0, 0.13, -0.096, c.darkWood, bevel: 0)
        windowSide(s, c, 0.10, 0.09, 0.182, 0.18, -0.21, frame: red)
        s.eaves(0.60, 0.22, 0.44, 0, 0.325, -0.19, IslePaint(0.30, 0.42, 0.44), topW: 0.60, topD: 0.05)
        s.rod(V3(-0.19, 0.572, -0.19), V3(0.19, 0.572, -0.19), 0.018, c.gold, seg: 8)
        // 鳥居
        let z: Float = 0.26
        for x in [Float(-0.24), 0.24] {
            s.cyl(0.042, 0.03, x, 0.035, z, black, seg: 12)
            s.rod(V3(x * 1.06, 0.05, z), V3(x, 0.56, z), 0.027, red, seg: 12)
        }
        s.box(0.56, 0.036, 0.040, 0, 0.42, z, red)
        s.box(0.64, 0.040, 0.060, 0, 0.555, z, red)
        for side in [Float(-1), 1] {
            s.at(side * 0.33, 0.572, z, roll: side * 0.22) { s.box(0.12, 0.040, 0.060, side * 0.03, -0.018, 0, red) }
            s.at(side * 0.33, 0.612, z, roll: side * 0.22) { s.box(0.15, 0.026, 0.080, side * 0.03, -0.016, 0, black) }
        }
        s.box(0.66, 0.026, 0.080, 0, 0.595, z, black)
        s.box(0.09, 0.10, 0.034, 0, 0.455, z, c.gold)
        s.box(0.06, 0.07, 0.038, 0, 0.47, z, black, bevel: 0)
        for i in 0..<5 { s.box(0.022, 0.035, 0.008, -0.12 + Float(i) * 0.06, 0.385, z + 0.022, c.white, bevel: 0) }
        // 石燈籠
        for x in [Float(-0.27), 0.27] {
            s.cyl(0.036, 0.02, x, 0.035, 0.06, c.stone, seg: 8)
            s.cyl(0.018, 0.10, x, 0.05, 0.06, c.stone, seg: 7)
            s.box(0.058, 0.05, 0.058, x, 0.15, 0.06, c.lit(IslePaint(1, 0.82, 0.48), day: 0.25), bevel: 0.004)
            s.hip(0.10, 0.045, 0.10, x, 0.20, 0.06, c.stone.shade(-0.14))
        }
        s.cyl(0.018, 0.10, 0.33, 0.03, -0.28, c.wood, seg: 6)
        s.cone(0.10, 0.02, 0.20, 0.33, 0.10, -0.28, c.darkLeaf, seg: 9)
        s.cone(0.07, 0.01, 0.16, 0.33, 0.22, -0.28, c.leaf, seg: 9)
    }

    private static func tram(_ s: IsleSculptor, _ c: Palette) {
        s.box(0.86, 0.03, 0.72, 0, 0, 0, c.stone.shade(-0.04))
        for i in 0..<9 { s.box(0.035, 0.014, 0.28, -0.38 + Float(i) * 0.095, 0.03, 0.10, c.darkWood, bevel: 0) }
        for z in [Float(0.02), 0.18] { s.box(0.86, 0.018, 0.016, 0, 0.042, z, c.iron, bevel: 0) }
        // 車身
        s.box(0.52, 0.035, 0.22, 0, 0.085, 0.10, c.iron)
        for x in [Float(-0.18), 0.18] {
            for z in [Float(0.0), 0.20] {
                s.at(x, 0.095, z, pitch: .pi / 2) { s.cyl(0.040, 0.02, 0, -0.01, 0, IslePaint(0.25, 0.27, 0.32), seg: 12) }
            }
        }
        s.box(0.66, 0.13, 0.26, 0, 0.115, 0.10, c.second, bevel: 0.03)
        s.box(0.665, 0.018, 0.265, 0, 0.225, 0.10, c.accent, bevel: 0.004)
        s.box(0.64, 0.17, 0.25, 0, 0.235, 0.10, c.main, bevel: 0.03)
        for i in 0..<5 { s.box(0.085, 0.10, 0.008, -0.225 + Float(i) * 0.1125, 0.268, 0.227, c.window, bevel: 0) }
        s.box(0.008, 0.11, 0.19, 0.322, 0.265, 0.10, c.window, bevel: 0)
        s.box(0.010, 0.11, 0.014, 0.324, 0.265, 0.10, c.main, bevel: 0)
        s.at(0.332, 0.175, 0.10, roll: -.pi / 2) { s.cyl(0.028, 0.012, 0, 0, 0, c.lit(IslePaint(1, 0.93, 0.70), day: 0.5), seg: 12) }
        s.box(0.09, 0.155, 0.010, -0.0, 0.12, 0.231, c.second.shade(0.18), bevel: 0)
        s.box(0.60, 0.035, 0.23, 0, 0.405, 0.10, c.second.shade(-0.1), bevel: 0.012)
        s.box(0.34, 0.035, 0.12, 0, 0.44, 0.10, c.main.shade(-0.08))
        s.box(0.012, 0.055, 0.14, 0.318, 0.385, 0.10, c.lit(c.accent, day: 0.35), bevel: 0)
        s.rod(V3(-0.07, 0.47, 0.10), V3(0.04, 0.56, 0.10), 0.008, c.iron)
        s.rod(V3(0.04, 0.56, 0.10), V3(-0.05, 0.645, 0.10), 0.008, c.iron)
        s.box(0.02, 0.012, 0.16, -0.05, 0.64, 0.10, c.iron, bevel: 0)
        s.rod(V3(-0.42, 0.66, 0.10), V3(0.42, 0.66, 0.10), 0.004, c.iron, seg: 4)
        for x in [Float(-0.40), 0.40] {
            s.cyl(0.013, 0.70, x, 0.03, -0.06, c.iron, seg: 7)
            s.rod(V3(x, 0.68, -0.06), V3(x, 0.68, 0.12), 0.008, c.iron)
        }
        // 候車亭
        s.box(0.56, 0.045, 0.18, 0, 0.03, -0.24, c.stone.shade(0.2))
        for x in [Float(-0.24), 0.24] { s.cyl(0.012, 0.36, x, 0.07, -0.18, c.wood, seg: 7) }
        s.box(0.52, 0.30, 0.02, 0, 0.075, -0.32, c.accent.shade(0.35))
        s.at(0, 0.42, -0.24, pitch: -0.14) { s.box(0.62, 0.03, 0.26, 0, 0, 0, c.second) }
        s.box(0.30, 0.02, 0.07, 0, 0.13, -0.28, c.wood)
        s.cyl(0.010, 0.34, 0.33, 0.03, -0.20, c.iron, seg: 6)
        s.at(0.33, 0.40, -0.20, pitch: .pi / 2) {
            s.cyl(0.055, 0.016, 0, -0.008, 0, c.second, seg: 14)
            s.cyl(0.036, 0.020, 0, -0.008, 0, c.white, seg: 14)
        }
    }

    private static func clockTower(_ s: IsleSculptor, _ c: Palette) {
        let trim = c.white, roof = c.second
        s.box(0.60, 0.05, 0.60, 0, 0, 0, c.darkStone)
        s.box(0.50, 0.05, 0.50, 0, 0.05, 0, c.stone)
        s.box(0.38, 0.22, 0.38, 0, 0.10, 0, c.main.shade(-0.08))
        s.box(0.42, 0.028, 0.42, 0, 0.32, 0, trim)
        s.box(0.32, 0.36, 0.32, 0, 0.345, 0, c.main)
        for (x, z) in [(Float(-0.155), Float(0.155)), (0.155, 0.155), (0.155, -0.155)] {
            s.box(0.045, 0.36, 0.045, x, 0.345, z, trim.shade(-0.06), bevel: 0.004)
        }
        s.box(0.41, 0.030, 0.41, 0, 0.70, 0, trim)
        s.box(0.35, 0.29, 0.35, 0, 0.73, 0, c.main.shade(0.08))
        s.box(0.42, 0.032, 0.42, 0, 1.02, 0, trim)
        // 正面與右側各一面鐘，指針停在 10:10
        for yaw in [Float(0), .pi / 2] {
            s.at(0, 0.875, 0, yaw: yaw) {
                s.at(0, 0, 0.176, pitch: .pi / 2) {
                    s.cyl(0.125, 0.016, 0, 0, 0, c.gold, seg: 28)
                    s.cyl(0.108, 0.020, 0, 0, 0, c.lit(IslePaint(1.0, 0.97, 0.88), day: 0.3), seg: 28)
                }
                for i in 0..<12 {
                    s.at(0, 0, 0.196, roll: Float(i) / 12 * 2 * .pi) {
                        s.box(i % 3 == 0 ? 0.013 : 0.007, 0.018, 0.006, 0, 0.082, 0, c.iron, bevel: 0)
                    }
                }
                s.at(0, 0, 0.198, roll: 0.95) { s.box(0.014, 0.058, 0.006, 0, -0.006, 0, c.iron, bevel: 0) }
                s.at(0, 0, 0.200, roll: -1.05) { s.box(0.010, 0.085, 0.006, 0, -0.006, 0, c.iron, bevel: 0) }
                s.ball(0.013, 0, 0, 0.203, c.gold, seg: 7)
                windowFront(s, c, 0.06, 0.14, -0.06, -0.44, 0.162)
                windowFront(s, c, 0.06, 0.14, 0.06, -0.44, 0.162)
            }
        }
        door(s, c, 0.12, 0.17, 0, 0.10, 0.192, c.darkWood)
        windowSide(s, c, 0.09, 0.10, 0.192, 0.15, 0)
        s.hip(0.46, 0.12, 0.46, 0, 1.05, 0, roof, topW: 0.55, topD: 0.55)
        s.hip(0.253, 0.26, 0.253, 0, 1.17, 0, roof.shade(0.08), topW: 0.08, topD: 0.08)
        s.cyl(0.008, 0.10, 0, 1.42, 0, c.gold, seg: 6)
        s.ball(0.022, 0, 1.53, 0, c.gold, seg: 8)
        for (x, z) in [(Float(-0.19), Float(0.19)), (0.19, 0.19), (0.19, -0.19)] {
            s.cone(0.026, 0.002, 0.11, x, 1.05, z, c.gold, seg: 8)
        }
        lamp(s, c, -0.33, 0.30)
        bush(s, c, 0.055, 0.32, 0.28, flower: c.accent)
    }

    private static func hotAirBalloon(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(5)
        s.cone(0.36, 0.34, 0.03, 0, 0, 0, c.grass, seg: 18)
        for (x, z) in [(Float(0.27), Float(0.18)), (-0.27, 0.18), (0, -0.30)] {
            s.cone(0.020, 0.012, 0.06, x, 0.02, z, c.wood, seg: 6)
        }
        bush(s, c, 0.05, -0.28, -0.14, flower: c.accent)
        s.box(0.12, 0.09, 0.09, 0.22, 0.03, -0.18, c.wood)
        s.moving(.bob(height: 0.10), 0, 0.16, 0) {
            let straw = IslePaint(0.78, 0.57, 0.34)
            s.hip(0.15, 0.13, 0.15, 0, 0, 0, straw, topW: 1.18, topD: 1.18)
            for i in 0..<3 { s.box(0.158 + Float(i) * 0.008, 0.008, 0.158 + Float(i) * 0.008, 0, 0.025 + Float(i) * 0.035, 0, straw.shade(-0.22), bevel: 0) }
            s.box(0.195, 0.022, 0.195, 0, 0.125, 0, c.darkWood)
            s.cone(0.020, 0, 0.06, 0, 0.26, 0, IslePaint(1.0, 0.70, 0.25, glow: 1), seg: 7)
            // 縫片氣球：依經線交錯上色
            let gores = 12, rows = 12
            func outline(_ t: Float) -> (Float, Float) {
                let a = t * .pi
                let r = t < 0.5 ? 0.07 + 0.275 * pow(sin(a), 0.85) : 0.345 * sin(a)
                return (max(0, r), 0.36 + 0.68 * t - 0.05 * sin(2 * a))
            }
            for g in 0..<gores {
                let a0 = Float(g) / Float(gores) * 2 * .pi, a1 = Float(g + 1) / Float(gores) * 2 * .pi
                let base = [c.second, c.main, c.accent, c.main][g % 4]
                let paint = base.glowing(0.06 + 0.22 * c.glow)
                for r in 0..<rows {
                    let (r0, y0) = outline(Float(r) / Float(rows)), (r1, y1) = outline(Float(r + 1) / Float(rows))
                    let quad = [
                        V3(cos(a1) * r0, y0, sin(a1) * r0), V3(cos(a0) * r0, y0, sin(a0) * r0),
                        V3(cos(a0) * r1, y1, sin(a0) * r1), V3(cos(a1) * r1, y1, sin(a1) * r1),
                    ]
                    s.polygon(quad, r >= 5 && r <= 6 ? c.accent.shade(-0.08).glowing(paint.glow) : paint)
                }
            }
            s.cyl(0.03, 0.012, 0, 1.035, 0, c.accent, seg: 10)
            for (x, z) in [(Float(-0.085), Float(-0.085)), (0.085, -0.085), (0.085, 0.085), (-0.085, 0.085)] {
                s.rod(V3(x, 0.14, z), V3(x * 0.75, 0.37, z * 0.75), 0.005, c.darkWood, seg: 4)
            }
            for x in [Float(-0.10), 0.10] { s.ball(0.024, x, 0.075, 0.085, IslePaint(0.86, 0.76, 0.58), sy: 1.2, seg: 7) }
        }
    }

    private static func carousel(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(4.5)
        s.cone(0.44, 0.42, 0.05, 0, 0, 0, c.stone, seg: 28)
        s.cyl(0.39, 0.035, 0, 0.05, 0, c.second, seg: 28)
        s.cyl(0.375, 0.010, 0, 0.082, 0, c.main, seg: 28)
        s.cyl(0.075, 0.50, 0, 0.09, 0, c.main.shade(-0.05), seg: 14)
        for i in 0..<7 where i % 2 == 0 { s.ring(0.078, 0.008, 0, 0.14 + Float(i) * 0.065, 0, c.gold, flat: true, seg: 16) }
        let colors = [c.white, c.second.shade(0.35), c.accent]
        s.moving(.spinY(symmetry: 2), 0, 0, 0) {
            for i in 0..<6 {
                let a = Float(i) / 6 * 2 * .pi
                let lift: Float = i % 3 == 1 ? 0.05 : i % 3 == 2 ? 0.025 : 0
                let coat = colors[i % 3]
                s.at(cos(a) * 0.27, 0.13 + lift, sin(a) * 0.27, yaw: -a) {
                    s.cyl(0.007, 0.46 - lift, 0, -0.045 - lift + lift, 0, c.gold, seg: 6)
                    // 小馬朝切線方向 (+z)
                    s.ball(0.048, 0, 0.075, 0, coat, sx: 0.72, sy: 0.82, sz: 1.45, seg: 10)
                    s.rod(V3(0, 0.09, 0.05), V3(0, 0.165, 0.085), 0.021, coat, seg: 7)
                    s.ball(0.026, 0, 0.172, 0.105, coat, sx: 0.75, sy: 0.8, sz: 1.5, seg: 8)
                    s.rod(V3(0, 0.12, 0.045), V3(0, 0.195, 0.075), 0.013, c.second.shade(-0.1), seg: 5)
                    s.box(0.075, 0.022, 0.050, 0, 0.105, -0.005, c.second, bevel: 0.005)
                    s.rod(V3(0, 0.09, -0.065), V3(0, 0.035, -0.105), 0.012, c.second.shade(-0.1), seg: 5)
                    for (x, z, k) in [(Float(-0.02), Float(0.045), Float(0.045)), (0.02, 0.045, 0.02), (-0.02, -0.045, -0.02), (0.02, -0.045, -0.045)] {
                        s.rod(V3(x, 0.06, z), V3(x, 0, z + k), 0.011, coat, seg: 5)
                    }
                }
            }
        }
        s.cyl(0.42, 0.065, 0, 0.575, 0, c.second, seg: 28)
        for i in 0..<28 where i % 2 == 0 {
            let a = Float(i) / 28 * 2 * .pi
            s.ball(0.016, cos(a) * 0.425, 0.605, sin(a) * 0.425, c.lit(IslePaint(1, 0.93, 0.66), day: 0.5), seg: 6)
        }
        s.cyl(0.43, 0.010, 0, 0.64, 0, c.gold, seg: 28)
        // 條紋帳頂
        let gores = 16
        for g in 0..<gores {
            let a0 = Float(g) / Float(gores) * 2 * .pi, a1 = Float(g + 1) / Float(gores) * 2 * .pi
            let paint = g % 2 == 0 ? c.second : c.main
            let rings: [(Float, Float)] = [(0.42, 0.65), (0.23, 0.76), (0.075, 0.90)]
            for r in 0..<2 {
                let (r0, y0) = rings[r], (r1, y1) = rings[r + 1]
                s.polygon([
                    V3(cos(a1) * r0, y0, sin(a1) * r0), V3(cos(a0) * r0, y0, sin(a0) * r0),
                    V3(cos(a0) * r1, y1, sin(a0) * r1), V3(cos(a1) * r1, y1, sin(a1) * r1),
                ], paint)
            }
        }
        s.cyl(0.08, 0.045, 0, 0.90, 0, c.gold, seg: 14)
        s.ball(0.052, 0, 0.965, 0, c.accent.finished(.metal), seg: 12)
        flag(s, 0, 1.0, 0, c.gold, c.second, h: 0.15)
    }

    private static func pagoda(_ s: IsleSculptor, _ c: Palette) {
        let post = c.second.shade(-0.1)
        let tile = c.second.r > c.second.b ? IslePaint(0.27, 0.36, 0.42) : c.second
        s.box(0.70, 0.05, 0.70, 0, 0, 0, c.stone.shade(-0.1))
        s.box(0.56, 0.05, 0.56, 0, 0.05, 0, c.stone.shade(0.1))
        s.box(0.16, 0.05, 0.08, 0, 0.0, 0.38, c.stone.shade(0.15))
        var y: Float = 0.10
        for level in 0..<5 {
            let k = 1 - Float(level) * 0.125
            let body = 0.35 * k, h: Float = level == 0 ? 0.17 : 0.115
            s.box(body, h, body, 0, y, 0, c.main)
            for x in [-body / 2, -body / 6, body / 6, body / 2] {
                s.box(0.022, h, 0.022, x, y, body / 2, post, bevel: 0.002)
                s.box(0.022, h, 0.022, body / 2, y, x, post, bevel: 0.002)
            }
            for yaw in [Float(0), .pi / 2] {
                s.at(0, 0, 0, yaw: yaw) {
                    s.box(body / 3 - 0.026, h - 0.035, 0.010, 0, y + 0.012, body / 2 + 0.004, level == 0 ? c.darkWood : c.window, bevel: 0)
                    if level > 0 {
                        for x in [-body / 3, body / 3] { s.box(body / 3 - 0.034, h * 0.45, 0.008, x, y + h * 0.35, body / 2 + 0.003, c.window, bevel: 0) }
                    }
                }
            }
            y += h
            let roofW = 0.66 * k
            s.eaves(roofW, 0.095, roofW, 0, y, 0, tile, topW: 0.38, topD: 0.38)
            for (sx, sz) in [(Float(-1), Float(1)), (1, 1), (1, -1)] {
                s.rod(V3(sx * roofW * 0.36, y + 0.045, sz * roofW * 0.36), V3(sx * roofW * 0.52, y + 0.05, sz * roofW * 0.52), 0.011, tile.shade(-0.2))
                s.ball(0.015, sx * roofW * 0.50, y - 0.022, sz * roofW * 0.50, c.lit(c.accent, day: 0.3), seg: 6)
            }
            y += 0.105
        }
        s.cyl(0.010, 0.28, 0, y - 0.01, 0, c.gold, seg: 7)
        s.cone(0.045, 0.02, 0.03, 0, y - 0.005, 0, c.gold, seg: 10)
        for i in 0..<4 { s.ring(0.034 - Float(i) * 0.005, 0.007, 0, y + 0.075 + Float(i) * 0.034, 0, c.gold, flat: true, seg: 14) }
        s.ball(0.020, 0, y + 0.275, 0, c.gold, seg: 8)
        s.cyl(0.018, 0.12, -0.30, 0.03, 0.26, c.wood, seg: 6)
        s.ball(0.085, -0.30, 0.19, 0.26, c.leaf, sy: 0.7, seg: 9)
    }

    private static func castle(_ s: IsleSculptor, _ c: Palette) {
        let cloud = IslePaint(0.97, 0.98, 1.0, glow: 0.12)
        for i in 0..<12 {
            let a = Float(i) / 12 * 2 * .pi
            s.ball(0.105 + 0.03 * Float(i * 5 % 3), cos(a) * 0.34, 0.05, sin(a) * 0.34, cloud, sy: 0.62, seg: 9)
        }
        s.cyl(0.34, 0.09, 0, 0.02, 0, cloud, seg: 20)
        func tower(_ x: Float, _ z: Float, _ r: Float, _ h: Float) {
            s.cone(r * 1.08, r, h, x, 0.08, z, c.main, seg: 16)
            s.cone(r, r * 1.22, 0.035, x, 0.08 + h, z, c.main.shade(-0.08), seg: 16)
            s.cyl(r * 1.22, 0.028, x, 0.115 + h, z, c.white, seg: 16)
            s.cone(r * 1.26, 0.006, r * 2.9, x, 0.142 + h, z, c.second, seg: 18)
            flag(s, x, 0.142 + h + r * 2.75, z, c.gold, c.accent, h: 0.10)
        }
        func slit(_ x: Float, _ y: Float, _ z: Float, _ yaw: Float) {
            s.at(x, y, z, yaw: yaw) { s.box(0.032, 0.065, 0.010, 0, 0, 0, c.window, bevel: 0) }
        }
        // 主樓
        s.box(0.32, 0.46, 0.30, 0, 0.08, -0.09, c.main.shade(0.05))
        for i in 0..<4 {
            s.box(0.05, 0.04, 0.035, -0.135 + Float(i) * 0.09, 0.54, 0.045, c.white, bevel: 0.003)
            s.box(0.035, 0.04, 0.05, 0.145, 0.54, -0.215 + Float(i) * 0.083, c.white, bevel: 0.003)
        }
        s.cone(0.115, 0.105, 0.26, 0, 0.54, -0.10, c.main, seg: 16)
        s.cyl(0.128, 0.028, 0, 0.80, -0.10, c.white, seg: 16)
        s.cone(0.140, 0.006, 0.34, 0, 0.828, -0.10, c.second, seg: 20)
        flag(s, 0, 1.15, -0.10, c.gold, c.accent, h: 0.13)
        slit(0, 0.64, 0.010, 0)
        slit(0.108, 0.64, -0.10, .pi / 2)
        for x in [Float(-0.08), 0.08] { slit(x, 0.36, 0.062, 0) }
        slit(0.162, 0.36, -0.04, .pi / 2)
        slit(0.162, 0.36, -0.15, .pi / 2)
        // 城牆與四塔
        s.box(0.46, 0.20, 0.05, 0, 0.08, 0.24, c.main.shade(-0.05))
        s.box(0.05, 0.20, 0.46, 0.25, 0.08, 0.01, c.main.shade(-0.05))
        s.box(0.05, 0.20, 0.46, -0.25, 0.08, 0.01, c.main.shade(-0.05))
        for i in 0..<6 {
            s.box(0.045, 0.035, 0.055, -0.19 + Float(i) * 0.076, 0.28, 0.24, c.white, bevel: 0.003)
            s.box(0.055, 0.035, 0.045, 0.25, 0.28, -0.18 + Float(i) * 0.076, c.white, bevel: 0.003)
        }
        tower(-0.25, 0.24, 0.072, 0.32)
        tower(0.25, 0.24, 0.072, 0.32)
        tower(0.25, -0.24, 0.072, 0.42)
        tower(-0.25, -0.24, 0.072, 0.42)
        slit(-0.25, 0.27, 0.316, 0)
        slit(0.25, 0.27, 0.316, 0)
        slit(0.326, 0.27, 0.24, .pi / 2)
        slit(0.326, 0.36, -0.24, .pi / 2)
        // 城門
        s.box(0.15, 0.16, 0.02, 0, 0.08, 0.268, c.stone, bevel: 0.004)
        s.box(0.105, 0.135, 0.022, 0, 0.08, 0.272, c.darkWood, bevel: 0.002)
        for x in [Float(-0.026), 0.026] { s.box(0.006, 0.135, 0.026, x, 0.08, 0.274, c.gold, bevel: 0) }
        s.box(0.12, 0.018, 0.14, 0, 0.075, 0.35, c.wood)
    }

    private static func rocket(_ s: IsleSculptor, _ c: Palette) {
        let steel = IslePaint(0.56, 0.61, 0.68, finish: .metal), hull = c.main.finished(.gloss)
        s.cyl(0.42, 0.04, 0, 0, 0, c.darkStone, seg: 24)
        s.cyl(0.35, 0.025, 0, 0.04, 0, c.stone, seg: 24)
        for i in 0..<12 {
            let a = Float(i) / 12 * 2 * .pi
            s.at(0, 0, 0, yaw: a) { s.box(0.05, 0.008, 0.035, 0, 0.062, 0.315, i % 2 == 0 ? IslePaint(0.98, 0.78, 0.20) : c.iron, bevel: 0) }
        }
        s.cone(0.09, 0.055, 0.07, 0, 0.13, 0, c.iron, seg: 16)
        s.cone(0.075, 0, 0.001, 0, 0.128, 0, IslePaint(1, 0.6, 0.2, glow: 0.9), seg: 14)
        let profile: [(Float, Float)] = [(0.105, 0.19), (0.148, 0.34), (0.160, 0.52), (0.150, 0.70), (0.118, 0.86), (0.072, 0.98)]
        for i in 0..<(profile.count - 1) {
            let (r0, y0) = profile[i], (r1, y1) = profile[i + 1]
            s.cone(r0, r1, y1 - y0, 0, y0, 0, hull, seg: 26)
        }
        s.ring(0.107, 0.010, 0, 0.20, 0, steel, flat: true)
        s.ring(0.150, 0.010, 0, 0.71, 0, c.second, flat: true)
        s.cone(0.074, 0.030, 0.10, 0, 0.98, 0, c.second, seg: 20)
        s.cone(0.030, 0.004, 0.08, 0, 1.08, 0, c.second.shade(0.12), seg: 14)
        s.ball(0.014, 0, 1.165, 0, c.lit(c.accent, day: 0.7), seg: 7)
        // 圓窗
        for (yaw, y, r) in [(Float(0), Float(0.62), Float(0.052)), (.pi / 2, 0.62, 0.052), (0, 0.46, 0.034), (.pi / 2, 0.46, 0.034), (.pi / 4, 0.55, 0.030)] {
            s.at(0, y, 0, yaw: yaw) {
                s.at(0, 0, 0.142, pitch: .pi / 2) {
                    s.cyl(r * 1.35, 0.030, 0, 0, 0, steel, seg: 16)
                    s.cyl(r, 0.034, 0, 0, 0, c.lit(c.accent, day: 0.35), seg: 16)
                }
            }
        }
        // 尾翼
        for i in 0..<4 {
            s.at(0, 0, 0, yaw: Float(i) * .pi / 2) {
                let t: Float = 0.013
                let pts = [V3(0, 0.44, 0.13), V3(0, 0.20, 0.09), V3(0, 0.07, 0.24), V3(0, 0.20, 0.27)]
                s.polygon(pts.map { $0 + V3(t, 0, 0) }.reversed(), c.second)
                s.polygon(pts.map { $0 - V3(t, 0, 0) }, c.second)
                for j in 0..<4 {
                    let p = pts[j], q = pts[(j + 1) % 4]
                    s.polygon([p - V3(t, 0, 0), p + V3(t, 0, 0), q + V3(t, 0, 0), q - V3(t, 0, 0)].reversed(), c.second.shade(-0.18))
                }
            }
        }
        // 發射塔
        for (x, z) in [(Float(-0.33), Float(-0.12)), (-0.23, -0.12), (-0.33, -0.22), (-0.23, -0.22)] { s.cyl(0.010, 0.86, x, 0.06, z, steel, seg: 6) }
        for i in 0..<6 {
            let y = 0.10 + Float(i) * 0.14
            s.rod(V3(-0.33, y, -0.12), V3(-0.23, y + 0.14, -0.12), 0.006, steel, seg: 4)
            s.rod(V3(-0.23, y, -0.12), V3(-0.23, y + 0.14, -0.22), 0.006, steel, seg: 4)
            s.box(0.12, 0.008, 0.12, -0.28, y, -0.17, steel, bevel: 0)
        }
        s.rod(V3(-0.23, 0.70, -0.13), V3(-0.12, 0.70, -0.07), 0.013, c.second)
        s.cyl(0.006, 0.14, -0.28, 0.80, -0.17, steel, seg: 5)
        s.ball(0.016, -0.28, 0.94, -0.17, IslePaint(1, 0.3, 0.25, glow: 0.9), seg: 7)
        s.smoke(0.12, 0.10, 0.16)
    }

    private static func snowGlobe(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(5)
        s.cone(0.36, 0.33, 0.06, 0, 0, 0, c.second.shade(-0.2), seg: 26)
        s.cone(0.31, 0.29, 0.12, 0, 0.06, 0, c.second, seg: 26)
        s.cyl(0.33, 0.035, 0, 0.18, 0, c.second.shade(0.12), seg: 26)
        s.box(0.20, 0.06, 0.012, 0, 0.09, 0.302, c.gold, bevel: 0.004)
        let snow = IslePaint(0.96, 0.98, 1.0, glow: 0.08)
        s.ball(0.30, 0, 0.215, 0, snow, sy: 0.28, from: 0.5, to: 1, seg: 20)
        // 球內小屋與雪松
        s.box(0.17, 0.12, 0.14, -0.05, 0.27, 0.0, IslePaint(0.72, 0.45, 0.30))
        s.gable(0.22, 0.10, 0.19, -0.05, 0.39, 0.0, snow, wall: IslePaint(0.72, 0.45, 0.30))
        s.box(0.045, 0.045, 0.010, -0.085, 0.315, 0.071, IslePaint(1, 0.84, 0.45, glow: 0.8), bevel: 0)
        s.box(0.040, 0.075, 0.010, -0.015, 0.27, 0.071, c.darkWood, bevel: 0)
        s.box(0.010, 0.045, 0.045, 0.036, 0.315, 0.0, IslePaint(1, 0.84, 0.45, glow: 0.8), bevel: 0)
        s.box(0.035, 0.08, 0.035, -0.10, 0.44, -0.03, c.stone)
        for (x, z, k) in [(Float(0.13), Float(-0.05), Float(1.0)), (0.15, 0.09, 0.62), (-0.17, -0.10, 0.75)] {
            for j in 0..<3 {
                let f = Float(j)
                s.cone((0.070 - f * 0.016) * k, 0.006, 0.105 * k, x, 0.27 + f * 0.065 * k, z, c.darkLeaf.shade(f * 0.05), seg: 9)
                s.cone((0.046 - f * 0.012) * k, 0.004, 0.060 * k, x, 0.32 + f * 0.065 * k, z, snow, seg: 9)
            }
        }
        s.ball(0.028, 0.06, 0.295, 0.14, snow, seg: 8)
        s.ball(0.020, 0.06, 0.332, 0.14, snow, seg: 8)
        s.moving(.spinY(symmetry: 3), 0, 0.47, 0) {
            for i in 0..<24 {
                let a = Float(i % 8) / 8 * 2 * .pi / 3 + Float(i / 8) * 2 * .pi / 3
                let r = 0.10 + 0.15 * Float((i % 8) * 5 % 7) / 7
                let y = -0.10 + 0.30 * Float((i % 8) * 3 % 8) / 8
                s.ball(0.011, cos(a) * r, y, sin(a) * r, IslePaint(1, 1, 1, glow: 0.7), seg: 5)
            }
        }
        s.ball(0.315, 0, 0.47, 0, c.main.faded(0.16).finished(.gloss), seg: 26)
        s.ball(0.052, -0.14, 0.665, 0.14, IslePaint(1, 1, 1, alpha: 0.55, glow: 0.8), sx: 1.0, sy: 0.7, sz: 0.55, seg: 9)
    }

    private static func sailingShip(_ s: IsleSculptor, _ c: Palette) {
        s.setLoop(4)
        let sea = IslePaint(0.30, 0.66, 0.80, glow: 0.08, finish: .gloss)
        s.cyl(0.43, 0.025, 0, 0, 0, c.stone.shade(-0.1), seg: 24)
        s.cyl(0.41, 0.020, 0, 0.015, 0, sea, seg: 24)
        for (x, z) in [(Float(0.26), Float(0.24)), (-0.24, 0.28), (-0.32, -0.12), (0.30, -0.14), (0.02, 0.33)] {
            s.box(0.09, 0.008, 0.014, x, 0.034, z, IslePaint(0.90, 0.97, 1.0), bevel: 0)
        }
        s.moving(.bob(height: 0.035), 0, 0.035, 0) {
            // 船殼：由多段肋骨放樣，船頭朝 +x
            let ribs: [(Float, Float, Float)] = [ // x, 半寬, 甲板高
                (-0.36, 0.085, 0.25), (-0.30, 0.108, 0.235), (-0.16, 0.125, 0.185), (0.02, 0.128, 0.165), (0.18, 0.108, 0.180), (0.30, 0.060, 0.215), (0.39, 0.006, 0.255),
            ]
            for i in 0..<(ribs.count - 1) {
                let (x0, w0, h0) = ribs[i], (x1, w1, h1) = ribs[i + 1]
                let bands: [(Float, Float, IslePaint)] = [(0, 0.45, c.main.shade(-0.28)), (0.45, 0.62, c.accent.finished(.metal)), (0.62, 1.0, c.main)]
                for (t0, t1, paint) in bands {
                    func p(_ x: Float, _ w: Float, _ h: Float, _ t: Float, _ side: Float) -> V3 {
                        V3(x * (0.86 + 0.14 * t), h * t, side * w * (0.42 + 0.58 * pow(t, 0.6)))
                    }
                    s.polygon([p(x0, w0, h0, t0, 1), p(x1, w1, h1, t0, 1), p(x1, w1, h1, t1, 1), p(x0, w0, h0, t1, 1)], paint)
                    s.polygon([p(x1, w1, h1, t0, -1), p(x0, w0, h0, t0, -1), p(x0, w0, h0, t1, -1), p(x1, w1, h1, t1, -1)], paint)
                }
                s.polygon([V3(x0, h0 - 0.02, w0 * 0.98), V3(x1, h1 - 0.02, w1 * 0.98), V3(x1, h1 - 0.02, -w1 * 0.98), V3(x0, h0 - 0.02, -w0 * 0.98)], c.wood.shade(0.35))
                for side in [Float(1), -1] {
                    s.rod(V3(x0, h0 + 0.012, side * w0), V3(x1, h1 + 0.012, side * w1), 0.010, c.accent.finished(.metal), seg: 5)
                }
            }
            s.polygon([V3(-0.31, 0, -0.036), V3(-0.31, 0, 0.036), V3(-0.36, 0.25, 0.085), V3(-0.36, 0.25, -0.085)], c.main.shade(-0.1))
            s.box(0.14, 0.085, 0.17, -0.27, 0.215, 0, c.main.shade(0.08))
            s.box(0.16, 0.014, 0.19, -0.27, 0.30, 0, c.accent.finished(.metal))
            for x in [Float(-0.30), -0.24] { s.box(0.032, 0.036, 0.006, x, 0.24, 0.088, c.window, bevel: 0) }
            for x in [Float(-0.14), -0.02, 0.10] { s.box(0.030, 0.030, 0.010, x, 0.118, 0.115, c.darkWood, bevel: 0) }
            s.rod(V3(0.34, 0.24, 0), V3(0.50, 0.33, 0), 0.011, c.wood)
            // 桅杆與鼓風帆
            func sail(_ x: Float, _ y: Float, _ w: Float, _ h: Float) {
                let n = 6
                func p(_ i: Int, _ j: Int) -> V3 {
                    let u = Float(i) / Float(n), v = Float(j) / 4
                    let belly = 0.075 * sin(u * .pi) * sin((0.15 + 0.85 * (1 - v)) * .pi * 0.72)
                    return V3(x + 0.012 + belly, y + h * v, (u - 0.5) * w * (1 - 0.18 * v))
                }
                for i in 0..<n {
                    for j in 0..<4 {
                        let quad = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
                        let paint = j == 1 ? c.accent : c.second
                        s.polygon(quad, paint)
                        s.polygon(quad.reversed(), paint.shade(-0.08))
                    }
                }
                s.rod(V3(x, y + h, -w * 0.45), V3(x, y + h, w * 0.45), 0.009, c.darkWood, seg: 5)
            }
            for (x, h, w) in [(Float(-0.16), Float(0.74), Float(0.30)), (0.05, 0.92, 0.36), (0.22, 0.72, 0.28)] {
                s.cone(0.015, 0.008, h, x, 0.15, 0, c.darkWood, seg: 8)
                sail(x, 0.15 + h * 0.20, w, h * 0.34)
                sail(x, 0.15 + h * 0.60, w * 0.74, h * 0.26)
                s.box(0.075, 0.035, 0.006, x + 0.04, 0.15 + h - 0.035, 0, c.accent, bevel: 0)
            }
            s.polygon([V3(0.24, 0.62, 0), V3(0.27, 0.30, 0), V3(0.48, 0.325, 0)], c.second)
            s.polygon([V3(0.48, 0.325, 0), V3(0.27, 0.30, 0), V3(0.24, 0.62, 0)], c.second)
        }
    }
}
