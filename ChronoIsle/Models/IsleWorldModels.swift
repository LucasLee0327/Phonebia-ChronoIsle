import Foundation
import SwiftUI

public enum IsleRendererStyle: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case sky3D = "sky3D"
    case sea25D = "sea25D"

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .sky3D: return "3D 浮空島"
        case .sea25D: return "2.5D 海島"
        }
    }

    public var fullTitle: String {
        switch self {
        case .sky3D: return "A. 3D 浮空奇蹟島（SceneKit）"
        case .sea25D: return "B. 2.5D 移軸微縮海島（SpriteKit）"
        }
    }

    public var symbolName: String {
        switch self {
        case .sky3D: return "cube.transparent"
        case .sea25D: return "square.grid.2x2"
        }
    }
}

public enum IsleTimeOfDay: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case auto = "auto"
    case dawn = "dawn"
    case day = "day"
    case dusk = "dusk"
    case night = "night"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return "自動"
        case .dawn: return "黎明"
        case .day: return "晴空"
        case .dusk: return "黃昏"
        case .night: return "夜景"
        }
    }

    public func resolved(at date: Date = Date(), calendar: Calendar = .current) -> ResolvedTimeOfDay {
        switch self {
        case .dawn: return .dawn
        case .day: return .day
        case .dusk: return .dusk
        case .night: return .night
        case .auto:
            let hour = calendar.component(.hour, from: date)
            if (5..<8).contains(hour) { return .dawn }
            if (8..<17).contains(hour) { return .day }
            if (17..<19).contains(hour) { return .dusk }
            return .night
        }
    }
}

public enum ResolvedTimeOfDay: String, Hashable, Sendable {
    case dawn, day, dusk, night

    public var displayName: String {
        switch self {
        case .dawn: return "黎明粉金"
        case .day: return "晴空青綠"
        case .dusk: return "黃昏珊瑚"
        case .night: return "霓虹夜景"
        }
    }

    public var isLit: Bool {
        self == .dusk || self == .night || self == .dawn
    }

    public var windowGlowStrength: CGFloat {
        switch self {
        case .day: return 0.10
        case .dawn: return 0.55
        case .dusk: return 0.85
        case .night: return 1.00
        }
    }
}

/// 稀有度。`ed1`–`ed4` 是已存在使用者手機裡的儲存值，不能改；畫面一律顯示 `label`。
public enum BuildingRarity: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case ed1Common = "ed1"
    case ed2Craft = "ed2"
    case ed3Landmark = "ed3"
    case ed4Wonder = "ed4"

    public var id: String { rawValue }

    public var tierRank: Int {
        switch self {
        case .ed1Common: return 1
        case .ed2Craft: return 2
        case .ed3Landmark: return 3
        case .ed4Wonder: return 4
        }
    }

    public var label: String {
        switch self {
        case .ed1Common: return "普通"
        case .ed2Craft: return "稀有"
        case .ed3Landmark: return "史詩"
        case .ed4Wonder: return "傳奇"
        }
    }

    public var hexColor: String {
        switch self {
        case .ed1Common: return "#60A5FA"
        case .ed2Craft: return "#34D399"
        case .ed3Landmark: return "#F59E0B"
        case .ed4Wonder: return "#FACC15"
        }
    }

    public var color: Color {
        IsleTheme.color(fromHex: hexColor)
    }
}

public enum BuildingArchetype: String, Codable, CaseIterable, Hashable, Sendable {
    case lighthouse
    case windmill
    case sakuraCabin
    case observatory
    case ramenStall
    case ferrisWheel
    case glassLibrary
    case bakery
    case onsenInn
    case goldenMonument
    case townhouses
    case campTent
    case mushroomHouse
    case koiGarden
    case treehouse
    case shrine
    case tram
    case clockTower
    case hotAirBalloon
    case carousel
    case pagoda
    case castle
    case rocket
    case snowGlobe
    case sailingShip
}

public struct IsleBuildingDefinition: Identifiable, Hashable, Sendable {
    public let key: String
    public let name: String
    /// 最早的 25 種造型；系列建築各有自己的模型，這裡是 nil。
    public let archetype: BuildingArchetype?
    public let rarity: BuildingRarity
    public let series: IsleSeries
    public let footprint: IsleFootprint
    public let primaryHex: String
    public let secondaryHex: String
    public let accentHex: String
    public let unlockHint: String
    public let subtitle: String
    public let isConditionalEasterEgg: Bool
    /// 條件彩蛋中，提示寫明「保底／神物」也能開出的，仍留在隨機池。
    public let canDropRandomly: Bool

    public init(
        key: String, name: String, archetype: BuildingArchetype? = nil, rarity: BuildingRarity,
        series: IsleSeries, footprint: IsleFootprint = .single,
        primaryHex: String, secondaryHex: String, accentHex: String,
        unlockHint: String, subtitle: String, isConditionalEasterEgg: Bool = false, canDropRandomly: Bool = false
    ) {
        self.key = key
        self.name = name
        self.archetype = archetype
        self.rarity = rarity
        self.series = series
        self.footprint = footprint
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.accentHex = accentHex
        self.unlockHint = unlockHint
        self.subtitle = subtitle
        self.isConditionalEasterEgg = isConditionalEasterEgg
        self.canDropRandomly = canDropRandomly
    }

    public var id: String { key }
}

public enum IsleBuildingCatalog {
    /// 最早的 42 棟在前（順序不變），後面接各系列的新建築。
    public static let allEntries: [IsleBuildingDefinition] = classics + IsleSeriesArt.all.map(\.definition)

    static let classics: [IsleBuildingDefinition] = [
        // Regular daily pool (26)
        IsleBuildingDefinition(
            key: "harbor_lighthouse", name: "海港燈塔", archetype: .lighthouse, rarity: .ed2Craft, series: .harbor,
            primaryHex: "#F8FAFC", secondaryHex: "#E11D48", accentHex: "#FEF08A",
            unlockHint: "日常開工禮盒", subtitle: "紅白條紋塔身，入夜後自動旋轉暖金光束", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "windmill_mill", name: "旋轉風車磨坊", archetype: .windmill, rarity: .ed1Common, series: .harvest,
            primaryHex: "#F5ECD6", secondaryHex: "#B45309", accentHex: "#FEF3C7",
            unlockHint: "日常開工禮盒", subtitle: "四葉木質帆輪隨時間持續轉動", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "sakura_cabin", name: "櫻花木屋", archetype: .sakuraCabin, rarity: .ed1Common, series: .hanami,
            primaryHex: "#F2E0CA", secondaryHex: "#DB2777", accentHex: "#F9A8D4",
            unlockHint: "日常開工禮盒", subtitle: "溫暖人字屋頂與盛開飄落的粉櫻樹", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "red_brick_bakery", name: "紅磚麵包坊", archetype: .bakery, rarity: .ed1Common, series: .harvest,
            primaryHex: "#E0664A", secondaryHex: "#9A3412", accentHex: "#FEF3C7",
            unlockHint: "日常開工禮盒", subtitle: "小煙囪緩緩冒出剛出爐的溫熱蒸氣", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "cliff_windmill", name: "海風青瓷風車", archetype: .windmill, rarity: .ed2Craft, series: .aegean,
            primaryHex: "#E0F2FE", secondaryHex: "#0284C7", accentHex: "#BAE6FD",
            unlockHint: "日常開工禮盒", subtitle: "藍白希臘海岸配色的輕巧風車", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "maple_teahouse", name: "楓紅山腰茶屋", archetype: .sakuraCabin, rarity: .ed2Craft, series: .hanami,
            primaryHex: "#FEF3C7", secondaryHex: "#C2410C", accentHex: "#FB923C",
            unlockHint: "日常開工禮盒", subtitle: "秋意濃厚的溫暖山間木屋", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "harbor_bistro", name: "珊瑚咖啡焙坊", archetype: .bakery, rarity: .ed2Craft, series: .harbor,
            primaryHex: "#FB7185", secondaryHex: "#881337", accentHex: "#FFE4E6",
            unlockHint: "日常開工禮盒", subtitle: "散發焦糖香氣的海岸小店", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "sky_ferris_wheel", name: "微型摩天輪", archetype: .ferrisWheel, rarity: .ed3Landmark, series: .carnival,
            primaryHex: "#E2E8F0", secondaryHex: "#A78BFA", accentHex: "#FACC15",
            unlockHint: "專注累積 3 小時或幸運開出", subtitle: "六色發光座艙緩緩畫過夜景天際", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "amber_observatory", name: "觀星天文亭", archetype: .observatory, rarity: .ed3Landmark, series: .galaxy,
            primaryHex: "#E2E8F0", secondaryHex: "#38BDF8", accentHex: "#F59E0B",
            unlockHint: "日常高稀有開箱或連勝加成", subtitle: "轉動黃銅望遠鏡守望 4000 週星空", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "sunset_lighthouse", name: "落日琥珀燈塔", archetype: .lighthouse, rarity: .ed3Landmark, series: .harbor,
            primaryHex: "#FEF3C7", secondaryHex: "#D97706", accentHex: "#FDE68A",
            unlockHint: "日常高稀有開箱", subtitle: "黃昏專屬的琥珀金條紋海岸燈塔", isConditionalEasterEgg: false
        ),

        IsleBuildingDefinition(
            key: "canal_townhouses", name: "運河彩色街屋", archetype: .townhouses, rarity: .ed1Common, series: .harvest,
            primaryHex: "#F4A261", secondaryHex: "#2A9D8F", accentHex: "#E9C46A",
            unlockHint: "日常開工禮盒", subtitle: "三棟並肩的窄街屋，傍晚一扇一扇亮起燈", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "star_camp_tent", name: "星空露營地", archetype: .campTent, rarity: .ed1Common, series: .sylvan,
            primaryHex: "#F2CC8F", secondaryHex: "#E07A5F", accentHex: "#FFB703",
            unlockHint: "日常開工禮盒", subtitle: "帆布帳篷、小營火與一截坐著發呆的木頭", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "mushroom_cottage", name: "紅傘蘑菇屋", archetype: .mushroomHouse, rarity: .ed1Common, series: .fable,
            primaryHex: "#FFF1DC", secondaryHex: "#E63946", accentHex: "#FFE8A3",
            unlockHint: "日常開工禮盒", subtitle: "圓滾滾的白點紅傘下，住著不滑手機的小精靈", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "koi_garden", name: "錦鯉拱橋庭園", archetype: .koiGarden, rarity: .ed1Common, series: .hanami,
            primaryHex: "#8FD3DE", secondaryHex: "#C8553D", accentHex: "#FF8C42",
            unlockHint: "日常開工禮盒", subtitle: "朱紅拱橋下，錦鯉慢慢游過的安靜水池", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "forest_treehouse", name: "樹梢秘密基地", archetype: .treehouse, rarity: .ed2Craft, series: .sylvan,
            primaryHex: "#C68B59", secondaryHex: "#4C9F70", accentHex: "#FFD166",
            unlockHint: "日常開工禮盒", subtitle: "搭在大樹上的小木屋，收訊不好剛剛好", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "mountain_shrine", name: "參道朱紅鳥居", archetype: .shrine, rarity: .ed2Craft, series: .hanami,
            primaryHex: "#F1E3D3", secondaryHex: "#D1382C", accentHex: "#FFD166",
            unlockHint: "日常開工禮盒", subtitle: "走過鳥居與石燈籠，把雜念留在外面", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "tram_stop", name: "叮噹路面電車", archetype: .tram, rarity: .ed2Craft, series: .voyage,
            primaryHex: "#FFF4D6", secondaryHex: "#2E7D5B", accentHex: "#FFC857",
            unlockHint: "日常開工禮盒", subtitle: "復古雙色電車準點進站，不等低頭族", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "mint_arcade_street", name: "薄荷騎樓老街", archetype: .townhouses, rarity: .ed2Craft, series: .lane,
            primaryHex: "#A8DADC", secondaryHex: "#E76F51", accentHex: "#FFE8A3",
            unlockHint: "日常開工禮盒", subtitle: "薄荷與珊瑚色的老街，走廊下總有一陣涼風", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "clock_tower", name: "守時鐘樓", archetype: .clockTower, rarity: .ed3Landmark, series: .mist,
            primaryHex: "#D9C2A0", secondaryHex: "#3D5A80", accentHex: "#FFD166",
            unlockHint: "日常高稀有開箱或連勝加成", subtitle: "四面大鐘守著全島，每一分鐘都算數", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "hot_air_balloon", name: "條紋熱氣球", archetype: .hotAirBalloon, rarity: .ed3Landmark, series: .carnival,
            primaryHex: "#FFF1DC", secondaryHex: "#EF476F", accentHex: "#FFD166",
            unlockHint: "日常高稀有開箱或連勝加成", subtitle: "繫在草地上輕輕起伏，隨時準備升空", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "carousel", name: "旋轉木馬", archetype: .carousel, rarity: .ed3Landmark, series: .carnival,
            primaryHex: "#FFF1E6", secondaryHex: "#F28482", accentHex: "#F6BD60",
            unlockHint: "日常高稀有開箱或連勝加成", subtitle: "金頂下的小馬一圈一圈，快樂不必無限下滑", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "five_story_pagoda", name: "朱雀五重塔", archetype: .pagoda, rarity: .ed3Landmark, series: .hanami,
            primaryHex: "#F1E3D3", secondaryHex: "#B23A2E", accentHex: "#F6BD60",
            unlockHint: "日常高稀有開箱或連勝加成", subtitle: "層層飛簷往上疊，像一天一天累積的專注", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "cloud_castle", name: "雲端城堡", archetype: .castle, rarity: .ed4Wonder, series: .fable,
            primaryHex: "#EDE7F6", secondaryHex: "#6D83F2", accentHex: "#FFD166",
            unlockHint: "奇蹟級開箱或保底必出", subtitle: "四座尖塔與飄揚旗幟，築在雲上的奇蹟之城", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "star_rocket", name: "逐星火箭", archetype: .rocket, rarity: .ed4Wonder, series: .galaxy,
            primaryHex: "#F8FAFC", secondaryHex: "#EF476F", accentHex: "#4CC9F0",
            unlockHint: "奇蹟級開箱或保底必出", subtitle: "倒數完成，載著你省下的時間飛向星空", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "snow_globe", name: "雪景水晶球", archetype: .snowGlobe, rarity: .ed4Wonder, series: .aurora,
            primaryHex: "#BDE7F5", secondaryHex: "#8D5B4C", accentHex: "#FFD166",
            unlockHint: "奇蹟級開箱或保底必出", subtitle: "水晶球裡永遠下著雪，小屋的燈永遠亮著", isConditionalEasterEgg: false
        ),
        IsleBuildingDefinition(
            key: "golden_galleon", name: "黃金遠航帆船", archetype: .sailingShip, rarity: .ed4Wonder, series: .harbor,
            primaryHex: "#9C6644", secondaryHex: "#FFF1DC", accentHex: "#FFC300",
            unlockHint: "奇蹟級開箱或保底必出", subtitle: "揚起金色船帆，航向沒有通知的海", isConditionalEasterEgg: false
        ),

        // Conditional Easter Eggs & High-Tier Wonders (16)
        IsleBuildingDefinition(
            key: "midnight_ramen_stall", name: "深夜大拇指拉麵攤", archetype: .ramenStall, rarity: .ed3Landmark, series: .yukemuri,
            primaryHex: "#A0663E", secondaryHex: "#E11D48", accentHex: "#FACC15",
            unlockHint: "凌晨 00:00–03:00 完成專注或擊退破戒", subtitle: "紅燈籠與暖熱拉麵蒸氣陪你度過深夜", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "morning_onsen_inn", name: "晨霧露天溫泉旅館", archetype: .onsenInn, rarity: .ed2Craft, series: .yukemuri,
            primaryHex: "#EEE2C8", secondaryHex: "#334155", accentHex: "#2DD4BF",
            unlockHint: "早晨 06:00–09:00 完成 1 場開工", subtitle: "翡翠溫泉池與裊裊晨霧療癒開機", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "floating_glass_library", name: "漂浮玻璃圖書館", archetype: .glassLibrary, rarity: .ed3Landmark, series: .folio,
            primaryHex: "#22D3EE", secondaryHex: "#0E7490", accentHex: "#F5BE60",
            unlockHint: "透過「改去讀書（導流）」累計 ≥ 5 次", subtitle: "半透明青色玻璃罩著金色暖光書架", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "golden_phone_monument", name: "黃金手機紀念碑", archetype: .goldenMonument, rarity: .ed4Wonder, series: .neon,
            primaryHex: "#E2E8F0", secondaryHex: "#FACC15", accentHex: "#FEF9C3",
            unlockHint: "連續 7 天零未修復廢墟", subtitle: "大理石基座上懸浮的鎮島金碑與環繞光碎片", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "neon_arcade_tower", name: "不夜城霓虹電玩塔", archetype: .ferrisWheel, rarity: .ed3Landmark, series: .neon,
            primaryHex: "#0F172A", secondaryHex: "#F43F5E", accentHex: "#22D3EE",
            unlockHint: "晚間 21:00–24:00 守住 3 場開工", subtitle: "賽博粉青霓虹配色的夜間地標摩天輪", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "polar_observatory", name: "極地碎冰觀測站", archetype: .observatory, rarity: .ed4Wonder, series: .aurora,
            primaryHex: "#F0F9FF", secondaryHex: "#0284C7", accentHex: "#67E8F9",
            unlockHint: "保底奇蹟或累計 10 小時專注", subtitle: "銀藍極光穹頂下的極地科學哨站", isConditionalEasterEgg: true, canDropRandomly: true
        ),
        IsleBuildingDefinition(
            key: "emerald_greenhouse", name: "雲端植物玻璃溫室", archetype: .glassLibrary, rarity: .ed2Craft, series: .sylvan,
            primaryHex: "#34D399", secondaryHex: "#047857", accentHex: "#FDE047",
            unlockHint: "單場專注 ≥ 45 分鐘解鎖", subtitle: "透光翠綠玻璃中綻放著金色陽光", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "starlit_onsen", name: "星泉檜木湯屋", archetype: .onsenInn, rarity: .ed3Landmark, series: .yukemuri,
            primaryHex: "#FDE68A", secondaryHex: "#1E293B", accentHex: "#38BDF8",
            unlockHint: "單日完成 2 場以上開工", subtitle: "星空映照在青藍溫泉水面的秘境湯屋", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "night_bento_cart", name: "宵夜燈籠小料理", archetype: .ramenStall, rarity: .ed2Craft, series: .yukemuri,
            primaryHex: "#78350F", secondaryHex: "#F59E0B", accentHex: "#FEF08A",
            unlockHint: "完成 3 次閃卡贖回或學習導流", subtitle: "暖黃提燈照亮自律的深夜角落", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "crown_aurora_monument", name: "極光紀律方尖碑", archetype: .goldenMonument, rarity: .ed4Wonder, series: .neon,
            primaryHex: "#334155", secondaryHex: "#38BDF8", accentHex: "#FACC15",
            unlockHint: "累計開工達 20 場或保底神物", subtitle: "深岩基座托起流光溢彩的雙色紀律方尖碑", isConditionalEasterEgg: true, canDropRandomly: true
        ),
        IsleBuildingDefinition(
            key: "century_clock_tower", name: "百場紀念鐘樓", archetype: .clockTower, rarity: .ed4Wonder, series: .mist,
            primaryHex: "#F8F4E3", secondaryHex: "#B8860B", accentHex: "#FFD700",
            unlockHint: "累計完成 100 場開工", subtitle: "鑲金鐘面記錄著第一百次說到做到", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "moonlit_pagoda", name: "月下琉璃塔", archetype: .pagoda, rarity: .ed4Wonder, series: .hanami,
            primaryHex: "#CFE8EF", secondaryHex: "#1F6F78", accentHex: "#B8F2E6",
            unlockHint: "連勝 14 天且沒有未修復的廢墟", subtitle: "琉璃瓦映著月光，整座塔像會呼吸", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "phoenix_treehouse", name: "浴火重生樹屋", archetype: .treehouse, rarity: .ed3Landmark, series: .sylvan,
            primaryHex: "#A0522D", secondaryHex: "#F77F00", accentHex: "#FCBF49",
            unlockHint: "累計重建 10 棟廢墟", subtitle: "金紅色的樹冠，獻給每一次重新站起來", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "night_express_tram", name: "長途夜行列車", archetype: .tram, rarity: .ed3Landmark, series: .voyage,
            primaryHex: "#2B2D5B", secondaryHex: "#7B2CBF", accentHex: "#FFD166",
            unlockHint: "單場專注 ≥ 90 分鐘", subtitle: "窗裡亮著暖燈，一路開到黎明", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "first_light_shrine", name: "初日金鳥居", archetype: .shrine, rarity: .ed3Landmark, series: .hanami,
            primaryHex: "#FFF1DC", secondaryHex: "#E09F3E", accentHex: "#FFF3B0",
            unlockHint: "清晨 04:00–06:00 完成 1 場開工", subtitle: "第一道光穿過金色鳥居，剛好照在你身上", isConditionalEasterEgg: true
        ),
        IsleBuildingDefinition(
            key: "weekend_rainbow_balloon", name: "週末彩虹氣球", archetype: .hotAirBalloon, rarity: .ed2Craft, series: .carnival,
            primaryHex: "#FFE66D", secondaryHex: "#4ECDC4", accentHex: "#FF6B6B",
            unlockHint: "週六或週日單日完成 2 場開工", subtitle: "假日也守住專注的人，才看得到的彩虹", isConditionalEasterEgg: true
        ),
    ]

    public static let byKey: [String: IsleBuildingDefinition] = Dictionary(
        uniqueKeysWithValues: allEntries.map { ($0.key, $0) }
    )

    public static func definition(for key: String) -> IsleBuildingDefinition {
        byKey[key] ?? allEntries[0]
    }
}

public struct IsleBuildingInstance: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var buildingKey: String
    public var gridX: Int
    public var gridY: Int
    public var unlockedAt: Date
    public var earnedReason: String
    public var isGiftBox: Bool
    public var isRuined: Bool
    public var isInWarehouse: Bool
    public var repairedAt: Date?
    /// 轉了幾個 90 度（0...3）。
    public var turn: Int
    /// 使用者指定加蓋的，不影響保底。
    public var isOrdered: Bool

    public init(
        id: UUID = UUID(),
        buildingKey: String,
        gridX: Int,
        gridY: Int,
        unlockedAt: Date = Date(),
        earnedReason: String = "專注開工落成",
        isGiftBox: Bool = false,
        isRuined: Bool = false,
        isInWarehouse: Bool = false,
        repairedAt: Date? = nil,
        turn: Int = 0,
        isOrdered: Bool = false
    ) {
        self.id = id
        self.buildingKey = buildingKey
        self.gridX = gridX
        self.gridY = gridY
        self.unlockedAt = unlockedAt
        self.earnedReason = earnedReason
        self.isGiftBox = isGiftBox
        self.isRuined = isRuined
        self.isInWarehouse = isInWarehouse
        self.repairedAt = repairedAt
        self.turn = ((turn % 4) + 4) % 4
        self.isOrdered = isOrdered
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.buildingKey = try c.decodeIfPresent(String.self, forKey: .buildingKey) ?? "harbor_lighthouse"
        self.gridX = try c.decodeIfPresent(Int.self, forKey: .gridX) ?? 2
        self.gridY = try c.decodeIfPresent(Int.self, forKey: .gridY) ?? 2
        self.unlockedAt = try c.decodeIfPresent(Date.self, forKey: .unlockedAt) ?? Date()
        self.earnedReason = try c.decodeIfPresent(String.self, forKey: .earnedReason) ?? "專注開工落成"
        self.isGiftBox = try c.decodeIfPresent(Bool.self, forKey: .isGiftBox) ?? false
        self.isRuined = try c.decodeIfPresent(Bool.self, forKey: .isRuined) ?? false
        self.isInWarehouse = try c.decodeIfPresent(Bool.self, forKey: .isInWarehouse) ?? false
        self.repairedAt = try c.decodeIfPresent(Date.self, forKey: .repairedAt)
        self.turn = (((try c.decodeIfPresent(Int.self, forKey: .turn) ?? 0) % 4) + 4) % 4
        self.isOrdered = try c.decodeIfPresent(Bool.self, forKey: .isOrdered) ?? false
    }

    public var definition: IsleBuildingDefinition {
        IsleBuildingCatalog.definition(for: buildingKey)
    }
}

public struct IsleWorldState: Codable, Hashable, Sendable {
    public var rendererStyle: IsleRendererStyle
    public var timeOfDayPreference: IsleTimeOfDay
    public var buildings: [IsleBuildingInstance]
    public var discoveredKeys: Set<String>
    public var pityCounter: Int
    public var totalGiftsUnboxed: Int
    public var totalRuinsRepaired: Int
    public var totalBuildingsRuined: Int
    public var lastReminderDayKey: String?
    /// 已開墾的板塊，依開墾順序；第一塊永遠是主島。
    public var lands: [IsleLand]
    /// 決定擴建三選一的內容；每位使用者不同，擴建之前不會變。
    public var offerSeed: Int
    /// 心願系列：大約一半的禮盒會從這個系列裡抽。
    public var wishSeries: String?
    /// 每天已經發過幾箱（`dayKey` → 箱數）。
    public var dailyGrants: [String: Int]
    /// 從這一刻之後開工的才算進每日結算。舊版存檔沒有這個欄位（nil），
    /// 更新後第一次開啟時補上，已經領過禮盒的專注才不會再算一次。
    public var rewardStart: Date?
    /// 條件已達成、等著送達的彩蛋。
    public var pendingEggs: [String]
    /// 使用者指定要再蓋一棟的建築。
    public var orders: [String]

    public init(
        rendererStyle: IsleRendererStyle = .sky3D,
        timeOfDayPreference: IsleTimeOfDay = .auto,
        buildings: [IsleBuildingInstance] = [],
        discoveredKeys: Set<String> = [],
        pityCounter: Int = 0,
        totalGiftsUnboxed: Int = 0,
        totalRuinsRepaired: Int = 0,
        totalBuildingsRuined: Int = 0,
        lastReminderDayKey: String? = nil,
        lands: [IsleLand] = [.home],
        offerSeed: Int = 0,
        wishSeries: String? = nil,
        dailyGrants: [String: Int] = [:],
        rewardStart: Date? = Date(timeIntervalSince1970: 0),
        pendingEggs: [String] = [],
        orders: [String] = []
    ) {
        self.rendererStyle = rendererStyle
        self.timeOfDayPreference = timeOfDayPreference
        self.buildings = buildings
        self.discoveredKeys = discoveredKeys
        self.pityCounter = max(0, pityCounter)
        self.totalGiftsUnboxed = max(0, totalGiftsUnboxed)
        self.totalRuinsRepaired = max(0, totalRuinsRepaired)
        self.totalBuildingsRuined = max(0, totalBuildingsRuined)
        self.lastReminderDayKey = lastReminderDayKey
        self.lands = Self.normalized(lands)
        self.offerSeed = offerSeed
        self.wishSeries = wishSeries
        self.dailyGrants = dailyGrants
        self.rewardStart = rewardStart
        self.pendingEggs = pendingEggs
        self.orders = orders
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.rendererStyle = try c.decodeIfPresent(IsleRendererStyle.self, forKey: .rendererStyle) ?? .sky3D
        self.timeOfDayPreference = try c.decodeIfPresent(IsleTimeOfDay.self, forKey: .timeOfDayPreference) ?? .auto
        self.buildings = try c.decodeIfPresent([IsleBuildingInstance].self, forKey: .buildings) ?? []
        self.discoveredKeys = try c.decodeIfPresent(Set<String>.self, forKey: .discoveredKeys) ?? []
        self.pityCounter = try c.decodeIfPresent(Int.self, forKey: .pityCounter) ?? 0
        self.totalGiftsUnboxed = try c.decodeIfPresent(Int.self, forKey: .totalGiftsUnboxed) ?? 0
        self.totalRuinsRepaired = try c.decodeIfPresent(Int.self, forKey: .totalRuinsRepaired) ?? 0
        self.totalBuildingsRuined = try c.decodeIfPresent(Int.self, forKey: .totalBuildingsRuined) ?? 0
        self.lastReminderDayKey = try c.decodeIfPresent(String.self, forKey: .lastReminderDayKey)
        self.lands = Self.normalized(try c.decodeIfPresent([IsleLand].self, forKey: .lands) ?? [])
        self.offerSeed = try c.decodeIfPresent(Int.self, forKey: .offerSeed) ?? Int.random(in: 1...9999)
        self.wishSeries = try c.decodeIfPresent(String.self, forKey: .wishSeries)
        self.dailyGrants = try c.decodeIfPresent([String: Int].self, forKey: .dailyGrants) ?? [:]
        self.rewardStart = try c.decodeIfPresent(Date.self, forKey: .rewardStart)
        self.pendingEggs = try c.decodeIfPresent([String].self, forKey: .pendingEggs) ?? []
        self.orders = try c.decodeIfPresent([String].self, forKey: .orders) ?? []
        // 舊版的島換成新地形後，壓在樹林、道路上的建築要移到旁邊的空地
        settle()
    }

    /// 主島一定在最前面、一定是初心原；去掉重複與座標離譜的板塊。
    private static func normalized(_ lands: [IsleLand]) -> [IsleLand] {
        var seen: Set<IslePlot> = [.home]
        let others = lands.filter {
            abs($0.plot.x) <= IsleExpansion.reach && abs($0.plot.y) <= IsleExpansion.reach && seen.insert($0.plot).inserted
        }
        return [.home] + others.prefix(IsleExpansion.maxPlots - 1)
    }

    public var placedBuildings: [IsleBuildingInstance] {
        buildings.filter { !$0.isInWarehouse }
    }

    public var warehouseBuildings: [IsleBuildingInstance] {
        buildings.filter { $0.isInWarehouse }
    }

    public var unopenedGifts: [IsleBuildingInstance] {
        buildings.filter { $0.isGiftBox }
    }

    public var ruinedBuildings: [IsleBuildingInstance] {
        buildings.filter { $0.isRuined && !$0.isGiftBox }
    }

    public var intactBuildings: [IsleBuildingInstance] {
        buildings.filter { !$0.isRuined && !$0.isGiftBox }
    }

    public var hasUnfixedRuins: Bool {
        !ruinedBuildings.isEmpty
    }
}

public enum IsleCameraMath {
    public static let minElevationDegrees: Float = 24.0
    public static let maxElevationDegrees: Float = 62.0
    public static let defaultElevationDegrees: Float = 36.0
    public static let defaultAzimuthDegrees: Float = 38.0
    public static let minDistance: Float = 6.5
    public static let maxDistance: Float = 21
    public static let defaultDistance: Float = 15.2
    /// 單座島從中心到邊緣的可視半徑，用來換算看全景要退多遠。
    private static let plotReach: Float = 5.0

    public static func clampedElevationDegrees(_ raw: Float) -> Float {
        max(minElevationDegrees, min(maxElevationDegrees, raw))
    }

    public static func clampedDistance(_ raw: Float, limit: Float = maxDistance) -> Float {
        max(minDistance, min(limit, raw))
    }

    /// 要把半徑 `reach` 內的島全部收進畫面，鏡頭該退多遠。`aspect` 是畫面寬高比，窄畫面要再退。
    public static func fittingDistance(reach: Float, aspect: Float = 1.1) -> Float {
        let width = max(0.4, min(1.1, aspect)) / 1.1
        return defaultDistance * (plotReach + max(0, reach)) / plotReach / width
    }

    /// Computes camera world position strictly ABOVE the island looking down at targetY.
    public static func orbitPosition(
        azimuthDegrees: Float,
        elevationDegrees: Float,
        distance: Float,
        targetY: Float = 0.35,
        limit: Float = maxDistance
    ) -> (x: Float, y: Float, z: Float) {
        let elev = clampedElevationDegrees(elevationDegrees) * .pi / 180.0
        let azim = azimuthDegrees * .pi / 180.0
        let d = clampedDistance(distance, limit: limit)
        let x = d * cos(elev) * sin(azim)
        let y = targetY + d * sin(elev)
        let z = d * cos(elev) * cos(azim)
        return (x, y, z)
    }
}
