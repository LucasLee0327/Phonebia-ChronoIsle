import Foundation

/// 一格地面長什麼樣子。
public enum IsleGround: Character, Hashable, Sendable {
    case grass = "."
    case paved = "p"
    case road = "="
    case bridge = "+"
    case stairs = "s"
    case water = "~"
    case grove = "T"
    case rock = "o"
    case flowers = "*"
    case crops = "w"
    case fountain = "f"

    /// 只有草地與鋪石能蓋房子；其他是風景。
    public var isBuildable: Bool { self == .grass || self == .paved }
    /// 人走得過去的路，相鄰時會自動接起來。
    var isPath: Bool { self == .road || self == .bridge || self == .stairs || self == .fountain }
    var isWater: Bool { self == .water || self == .bridge }
}

/// 板塊的生態：決定草色、樹種與花色。
public enum IsleBiome: String, CaseIterable, Hashable, Sendable {
    case meadow, sakura, autumn, lavender, snow, desert, moss, tropic, harvest, stone
}

/// 一款 7×7 的板塊地形。所有板塊一樣大、無縫相接，差別在風景。
/// 儲存在使用者手機裡的是 `rawValue`，已發布的名稱不能改。
public enum IslePlate: String, CaseIterable, Hashable, Sendable, Identifiable {
    case home
    case crossroads, brook, overlook, terraces, mirrorLake, sakuraLane, mapleBend, lavenderHill, snowfield, oasis
    case oldTown, deepwood, crescentBay, twinHills, delta, crag, wheatWaves, pilgrimSteps, palmShore, alpine, mapleCreek, orchard

    public var id: String { rawValue }

    /// 板塊邊長。`localX`、`localY` 從 -1 到 5，正中央是 2；主島最早的 5×5 就是 0...4。
    public static let span = 7
    public static let localRange = -1...5

    /// 擴建時挑得到的款式。
    public static let choices: [IslePlate] = allCases.filter { $0 != .home }

    struct Plan {
        let title: String
        let blurb: String
        let biome: IsleBiome
        /// 由後往前一排一排畫；畫面上會轉 45 度，左上角在最後面。
        let rows: [String]
        /// 每格的高度（0、1、2 層），沒寫就是平地。
        var levels: [String] = []
    }

    public var title: String { plan.title }
    public var blurb: String { plan.blurb }
    public var biome: IsleBiome { plan.biome }

    /// 道路一律從每邊的正中間出去，任何兩塊相接都對得上。
    var plan: Plan {
        switch self {
        case .home: return Plan(title: "初心原", blurb: "一切開始的地方", biome: .meadow, rows: [
            "TT*=*TT",
            "T.....~",
            "*.....~",
            "=.....=",
            "*......",
            "T......",
            "*..=..*"])
        case .crossroads: return Plan(title: "噴泉街口", blurb: "四條石板路在噴泉前相遇", biome: .meadow, rows: [
            "...=...",
            ".pp=pp.",
            ".pp=pp.",
            "===f===",
            ".pp=pp.",
            ".pp=pp.",
            "...=..."])
        case .brook: return Plan(title: "石橋溪畔", blurb: "小溪繞過草地，石橋通往對岸", biome: .meadow, rows: [
            "..~=..T",
            "..~=...",
            ".~~=...",
            "=+=====",
            ".~.=...",
            "~~.=...",
            "~*.=..."])
        case .overlook: return Plan(title: "觀景台地", blurb: "爬上石階，整片海都是你的", biome: .meadow, rows: [
            "T..=..T",
            "...=...",
            "...=...",
            "*o*s*o*",
            "...=...",
            "...=...",
            "...=..."], levels: ["1111111", "1111111", "1111111"])
        case .terraces: return Plan(title: "晨霧梯田", blurb: "三層水田，一層比一層更靠近雲", biome: .moss, rows: [
            "T..=..T",
            "...=...",
            "wwwswww",
            "...=...",
            "wwwswww",
            "...=...",
            "...=..."], levels: ["2222222", "2222222", "1111111", "1111111"])
        case .mirrorLake: return Plan(title: "鏡湖", blurb: "沒有風的時候，湖面會裝下整片天空", biome: .meadow, rows: [
            "TT...T.",
            "T..~~..",
            "..~~~..",
            ".~~~~..",
            ".~~~...",
            "*.....*",
            "......."])
        case .sakuraLane: return Plan(title: "花見小路", blurb: "兩排櫻花，走慢一點", biome: .sakura, rows: [
            "T..=..T",
            "*..=..*",
            "T..=..T",
            "*..=..*",
            "T..=..T",
            "*..=..*",
            "*..=..*"])
        case .mapleBend: return Plan(title: "楓林轉角", blurb: "轉過這個彎，就是秋天", biome: .autumn, rows: [
            "TT.=..T",
            "T..=...",
            "...=...",
            "...====",
            ".......",
            "o......",
            "**....*"])
        case .lavenderHill: return Plan(title: "薰衣草坡", blurb: "紫色的坡地，連風都有香味", biome: .lavender, rows: [
            "T.....T",
            ".......",
            "wwwswww",
            "...=...",
            "www=www",
            "...=...",
            "...=..."], levels: ["1111111", "1111111"])
        case .snowfield: return Plan(title: "初雪原野", blurb: "結冰的湖，和還沒有人踩過的雪", biome: .snow, rows: [
            "TTT.T.T",
            "T......",
            "...~~..",
            "..~~~..",
            "..~~...",
            "o.....*",
            "......."])
        case .oasis: return Plan(title: "沙丘綠洲", blurb: "走了很遠才遇見的一汪水", biome: .desert, rows: [
            "o.....T",
            ".o.....",
            "..T~~..",
            "..~~~..",
            "..~~*..",
            ".......",
            "*.....o"])
        case .oldTown: return Plan(title: "環城老街", blurb: "石板路繞一圈，又回到廣場", biome: .stone, rows: [
            "TpppppT",
            "ppppppp",
            "pp===pp",
            "===f===",
            "pp===pp",
            "ppppppp",
            "*ppppp*"])
        case .deepwood: return Plan(title: "密林小徑", blurb: "樹很高，路很短，剛好藏一個祕密", biome: .moss, rows: [
            "TTT=TTT",
            "T..=..T",
            "...=...",
            "...====",
            ".......",
            "T.....*",
            "**....."])
        case .crescentBay: return Plan(title: "月牙灣", blurb: "海水彎進來，想多待一會", biome: .tropic, rows: [
            "T..=..T",
            "...=...",
            "...=...",
            "====..~",
            ".....~~",
            "....~~~",
            "*..~~~~"])
        case .twinHills: return Plan(title: "雙子丘", blurb: "兩座小丘隔著一條路互相打招呼", biome: .meadow, rows: [
            "..T=T..",
            "...=...",
            ".s.=.s.",
            "=======",
            ".......",
            "..*.*..",
            "......."], levels: ["1110111", "1110111"])
        case .delta: return Plan(title: "雙橋三角洲", blurb: "河流在這裡想了一下，決定分成兩條", biome: .meadow, rows: [
            "T..~..T",
            "...~...",
            "..~~~..",
            "==+=+==",
            "..~.~..",
            ".~~.~~.",
            ".~...~."])
        case .crag: return Plan(title: "風蝕岩岬", blurb: "最硬的石頭，也被海風說服了", biome: .stone, rows: [
            "oo....T",
            "o......",
            ".......",
            ".......",
            "..s....",
            "......*",
            "o....**"], levels: ["2221111", "2221111", "2211111", "1111000"])
        case .wheatWaves: return Plan(title: "金色麥浪", blurb: "風一吹，整片田都在鞠躬", biome: .harvest, rows: [
            "www=www",
            "...=...",
            "...=...",
            "...=...",
            "...=...",
            "...=...",
            "www=www"])
        case .pilgrimSteps: return Plan(title: "石階參道", blurb: "每一階都算數", biome: .moss, rows: [
            "TT...TT",
            "...p...",
            "T..s..T",
            "...=...",
            "*..s..*",
            "...=...",
            "...=..."], levels: ["2222222", "2222222", "1111111", "1111111"])
        case .palmShore: return Plan(title: "椰影白沙", blurb: "鞋子脫掉，今天沒有通知", biome: .tropic, rows: [
            "T.T...T",
            "T......",
            "....~~.",
            "...~~..",
            ".......",
            "*.....*",
            "..*...."])
        case .alpine: return Plan(title: "雪嶺", blurb: "空氣很薄，心很靜", biome: .snow, rows: [
            "TToooTT",
            "T.....T",
            ".......",
            "o*osoo*",
            ".......",
            ".......",
            "T.....o"], levels: ["2222222", "1111111", "1111111"])
        case .mapleCreek: return Plan(title: "流楓溪谷", blurb: "落葉搭著溪水，去看下一個季節", biome: .autumn, rows: [
            "...=~.T",
            "...=~~.",
            "...=.~.",
            "=====+=",
            "...=.~~",
            "...=..~",
            "*..=..*"])
        case .orchard: return Plan(title: "花果園", blurb: "春天開花，秋天結果，中間好好專心", biome: .harvest, rows: [
            "T.T=T.T",
            "...=...",
            "*..=..*",
            "===f===",
            "...=...",
            "...=...",
            "ww.=.ww"])
        }
    }

    // MARK: - 查詢

    struct Cell: Hashable, Sendable {
        let ground: IsleGround
        let level: Int
    }

    private static let table: [IslePlate: [[Cell]]] = Dictionary(uniqueKeysWithValues: allCases.map { plate in
        let plan = plate.plan
        let cells = plan.rows.enumerated().map { y, row in
            let heights = y < plan.levels.count ? plan.levels[y].map { $0.wholeNumberValue ?? 0 } : []
            return row.enumerated().map { x, mark in
                Cell(ground: IsleGround(rawValue: mark) ?? .grass, level: x < heights.count ? heights[x] : 0)
            }
        }
        return (plate, cells)
    })

    /// `turn` 是這塊地轉了幾個 90 度；座標是轉好之後的位置。
    func cell(_ localX: Int, _ localY: Int, turn: Int = 0) -> Cell? {
        let back = IsleTile(localX - 2, localY - 2).turned(4 - ((turn % 4) + 4) % 4)
        let x = back.x + 3, y = back.y + 3
        guard let rows = Self.table[self], rows.indices.contains(y), rows[y].indices.contains(x) else { return nil }
        return rows[y][x]
    }

    public var capacity: Int { Self.table[self]?.joined().filter(\.ground.isBuildable).count ?? 0 }

    /// 舊版用外框形狀區分島嶼；升級時換成氣質最接近的地形。
    static func replacing(shape: String) -> IslePlate {
        switch shape {
        case "square": return .home
        case "heart": return .sakuraLane
        case "crescent": return .crescentBay
        case "atoll": return .mirrorLake
        case "clover": return .orchard
        case "terrace": return .terraces
        case "reef": return .palmShore
        case "boomerang": return .mapleBend
        case "butterfly": return .twinHills
        default: return .mirrorLake
        }
    }
}
