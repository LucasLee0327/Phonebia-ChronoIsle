import Foundation

/// 島的形狀。主島固定是方形；擴建時從其他形狀挑一種，每種只用一次，所以九座島都不一樣。
/// 每種形狀都有 24 格以上，擴建條件（每 20 棟一座）才會永遠早於島滿。
public enum IsleShape: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case square, heart, crescent, atoll, clover, terrace, reef, boomerang, butterfly

    public var id: String { rawValue }

    /// 一座島最多佔 7×7；`localX`、`localY` 從 -1 到 5，正中央是 2。
    public static let span = 7
    public static let localRange = -1...5

    public var title: String {
        switch self {
        case .square: return "方形島"
        case .heart: return "愛心島"
        case .crescent: return "月牙島"
        case .atoll: return "環礁島"
        case .clover: return "幸運草島"
        case .terrace: return "階梯島"
        case .reef: return "長灘島"
        case .boomerang: return "迴力鏢島"
        case .butterfly: return "蝴蝶島"
        }
    }

    /// 由後往前一排一排畫，`#` 是可以蓋房子的地。畫面上會轉 45 度：左上角在最後面。
    /// 橋接在第 3 排（左右）與第 5 欄（前後），這兩條線上一定要有地。
    private var map: [String] {
        switch self {
        case .square: return [
            ".......",
            ".#####.",
            ".#####.",
            ".#####.",
            ".#####.",
            ".#####.",
            "......."]
        case .heart: return [
            "...##..",
            "...###.",
            "...###.",
            "######.",
            "######.",
            ".#####.",
            "......."]
        case .crescent: return [
            "..####.",
            ".######",
            "####.##",
            "###....",
            "###....",
            ".####..",
            "..###.."]
        case .atoll: return [
            "..###..",
            ".#####.",
            "##...##",
            "##...##",
            "##...##",
            ".#####.",
            "..###.."]
        case .clover: return [
            ".##.##.",
            "###.###",
            "#######",
            "..###..",
            "#######",
            "###.###",
            ".##.##."]
        case .terrace: return [
            "...#...",
            "..###..",
            ".#####.",
            "#######",
            ".#####.",
            "..###..",
            "...#..."]
        case .reef: return [
            "....###",
            "...####",
            "..####.",
            ".####..",
            "####...",
            "###....",
            "##....."]
        case .boomerang: return [
            "#######",
            "#######",
            "###....",
            "###....",
            "###....",
            "###....",
            "......."]
        case .butterfly: return [
            "...####",
            "...####",
            "...####",
            "#######",
            "####...",
            "####...",
            "####..."]
        }
    }

    /// 可以蓋房子的格子，由後往前。
    public var cells: [IsleTile] { Self.table[self] ?? [] }
    public var capacity: Int { cells.count }

    public func contains(_ localX: Int, _ localY: Int) -> Bool {
        Self.lookup[self]?.contains(IsleTile(localX, localY)) ?? false
    }

    private static let table: [IsleShape: [IsleTile]] = Dictionary(uniqueKeysWithValues: allCases.map { shape in
        (shape, shape.map.enumerated().flatMap { row, line in
            line.enumerated().compactMap { column, mark in mark == "#" ? IsleTile(column - 1, row - 1) : nil }
        })
    })
    private static let lookup: [IsleShape: Set<IsleTile>] = table.mapValues(Set.init)

    /// 某一排（或某一欄）最外側的格子，橋從這裡搭出去。
    func edges(alongX: Bool, lane: Int) -> (low: Int, high: Int) {
        let line = cells.filter { (alongX ? $0.y : $0.x) == lane }.map { alongX ? $0.x : $0.y }
        return (line.min() ?? 0, line.max() ?? 4)
    }

    /// 較新版本的形狀認不得時退回方形，不讓整份紀錄讀取失敗。
    public init(from decoder: Decoder) throws {
        self = IsleShape(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .square
    }
}
