import Foundation
import SwiftUI

/// 建築系列。每個系列 12 棟，集滿送一塊新板塊。`rawValue` 會存進使用者的紀錄，不能改。
public enum IsleSeries: String, CaseIterable, Hashable, Sendable, Identifiable {
    case hanami, yukemuri, harbor, harvest, aegean, carnival, neon, galaxy, aurora
    case fable, sylvan, mist, voyage, folio, lane, oasis, jiangnan

    public static let size = 12
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .hanami: return "浮世花見"
        case .yukemuri: return "湯煙小巷"
        case .harbor: return "海角來信"
        case .harvest: return "晨麥與風"
        case .aegean: return "蔚藍假期"
        case .carnival: return "不散的遊園會"
        case .neon: return "霓虹未眠"
        case .galaxy: return "銀河驛站"
        case .aurora: return "極光雪國"
        case .fable: return "雲上童話"
        case .sylvan: return "森之低語"
        case .mist: return "霧都舊夢"
        case .voyage: return "遠行時刻"
        case .folio: return "書頁之間"
        case .lane: return "巷口日常"
        case .oasis: return "沙海拾光"
        case .jiangnan: return "江南煙雨"
        }
    }

    public var blurb: String {
        switch self {
        case .hanami: return "花期很短，所以值得抬頭。"
        case .yukemuri: return "熱湯、燈籠，和不趕時間的夜晚。"
        case .harbor: return "每一封信，都帶著一點鹽的味道。"
        case .harvest: return "天亮以前，風已經在田裡工作了。"
        case .aegean: return "白牆、藍頂，陽光剛剛好。"
        case .carnival: return "最後一首歌結束前，誰都不必回家。"
        case .neon: return "城市醒著，你可以先睡。"
        case .galaxy: return "下一班開往星星的車，準點出發。"
        case .aurora: return "天空安靜地換了一種顏色。"
        case .fable: return "故事的最後，大家都放下了手機。"
        case .sylvan: return "樹不說話，但它們都聽見了。"
        case .mist: return "鐘聲穿過霧，提醒你現在幾點。"
        case .voyage: return "出發的意義，是知道自己想去哪裡。"
        case .folio: return "翻過這一頁，又多懂了一點。"
        case .lane: return "轉角那盞燈，永遠替你留著。"
        case .oasis: return "沙會移動，星星不會。"
        case .jiangnan: return "雨落在瓦上，時間就慢了下來。"
        }
    }

    public var symbolName: String {
        switch self {
        case .hanami: return "leaf.fill"
        case .yukemuri: return "flame.fill"
        case .harbor: return "ferry.fill"
        case .harvest: return "sun.haze.fill"
        case .aegean: return "sun.max.fill"
        case .carnival: return "party.popper.fill"
        case .neon: return "building.2.fill"
        case .galaxy: return "moon.stars.fill"
        case .aurora: return "snowflake"
        case .fable: return "wand.and.stars"
        case .sylvan: return "tree.fill"
        case .mist: return "cloud.fog.fill"
        case .voyage: return "airplane"
        case .folio: return "book.fill"
        case .lane: return "house.fill"
        case .oasis: return "sun.dust.fill"
        case .jiangnan: return "cloud.rain.fill"
        }
    }

    public var hexColor: String {
        switch self {
        case .hanami: return "#F9A8D4"
        case .yukemuri: return "#FB923C"
        case .harbor: return "#38BDF8"
        case .harvest: return "#FACC15"
        case .aegean: return "#60A5FA"
        case .carnival: return "#F472B6"
        case .neon: return "#E879F9"
        case .galaxy: return "#A78BFA"
        case .aurora: return "#67E8F9"
        case .fable: return "#C4B5FD"
        case .sylvan: return "#4ADE80"
        case .mist: return "#94A3B8"
        case .voyage: return "#2DD4BF"
        case .folio: return "#FBBF24"
        case .lane: return "#F87171"
        case .oasis: return "#FDBA74"
        case .jiangnan: return "#5EEAD4"
        }
    }

    public var color: Color { IsleTheme.color(fromHex: hexColor) }

    /// 依稀有度由低到高排好。
    public var entries: [IsleBuildingDefinition] { Self.grouped[self] ?? [] }

    private static let grouped: [IsleSeries: [IsleBuildingDefinition]] =
        Dictionary(grouping: IsleBuildingCatalog.allEntries, by: \.series).mapValues { list in
            list.enumerated().sorted { ($0.element.rarity.tierRank, $0.offset) < ($1.element.rarity.tierRank, $1.offset) }.map(\.element)
        }

    public func discoveredCount(in keys: Set<String>) -> Int { entries.filter { keys.contains($0.key) }.count }
    public func isComplete(in keys: Set<String>) -> Bool { !entries.isEmpty && entries.allSatisfy { keys.contains($0.key) } }
}
