import Foundation

/// 系列建築的一筆資料：圖鑑資訊加上造型。模型以佔地中心為原點，正面朝 +z。
struct IsleSeriesArt: @unchecked Sendable {
    typealias Sculpt = (IsleSculptor, IslePalette) -> Void

    let definition: IsleBuildingDefinition
    let sculpt: Sculpt

    init(
        _ series: IsleSeries, _ key: String, _ name: String, _ rarity: BuildingRarity, _ footprint: IsleFootprint,
        _ main: String, _ second: String, _ accent: String, _ subtitle: String, _ sculpt: @escaping Sculpt
    ) {
        let hint: String
        switch rarity {
        case .ed1Common, .ed2Craft: hint = "日常開工禮盒"
        case .ed3Landmark: hint = "日常高稀有開箱或連勝加成"
        case .ed4Wonder: hint = "傳奇開箱或保底必出"
        }
        definition = IsleBuildingDefinition(
            key: key, name: name, rarity: rarity, series: series, footprint: footprint,
            primaryHex: main, secondaryHex: second, accentHex: accent,
            unlockHint: hint, subtitle: subtitle
        )
        self.sculpt = sculpt
    }

    static let all: [IsleSeriesArt] = [
        hanami, yukemuri, harbor, harvest, aegean, carnival, neon, galaxy, aurora,
        fable, sylvan, mist, voyage, folio, lane, oasis, jiangnan,
    ].flatMap { $0 }

    static let byKey: [String: IsleSeriesArt] = Dictionary(uniqueKeysWithValues: all.map { ($0.definition.key, $0) })
}
