import SwiftUI
import UIKit

public enum IsleTheme {
    // MARK: - Chrono Isle Palette (Deep Ocean Slate × Dawn Amber × Island Mint)
    public static let deepOceanSlate = Color(red: 0.059, green: 0.125, blue: 0.196)   // #0F2032
    public static let islandSurface = Color(red: 0.086, green: 0.169, blue: 0.259)    // #162B42
    public static let elevatedDeck = Color(red: 0.118, green: 0.227, blue: 0.373)     // #1E3A5F

    public static let foamIvory = Color(red: 0.973, green: 0.980, blue: 0.988)        // #F8FAFC
    public static let mistSecondary = Color(red: 0.580, green: 0.639, blue: 0.722)    // #94A3B8

    public static let dawnAmber = Color(red: 0.961, green: 0.620, blue: 0.043)        // #F59E0B
    public static let islandMint = Color(red: 0.455, green: 0.776, blue: 0.616)       // #74C69D
    public static let sunsetCoral = Color(red: 0.984, green: 0.443, blue: 0.522)      // #FB7185
    public static let skyCyan = Color(red: 0.220, green: 0.741, blue: 0.973)          // #38BDF8
    public static let breakingRed = Color(red: 0.863, green: 0.149, blue: 0.149)      // #DC2626
    public static let cautionYellow = Color(red: 0.980, green: 0.800, blue: 0.082)    // #FACC15

    public static let hairline = Color.white.opacity(0.12)

    // Semantic aliases used by shared defensive views
    public static let cinemaObsidian = deepOceanSlate
    public static let celluloidSurface = islandSurface
    public static let elevatedReel = elevatedDeck
    public static let ivoryInk = foamIvory
    public static let silverHalideSecondary = mistSecondary
    public static let kodakGold = dawnAmber
    public static let safelightRed = breakingRed
    public static let patinaGreen = islandMint
    public static let tealAccent = skyCyan
    public static let orangeAccent = Color(red: 0.976, green: 0.451, blue: 0.086)
    public static let hazardAmber = dawnAmber

    public static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (245, 158, 11)
        }
        return Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    // MARK: - Typography (SF Pro Rounded + SF Mono Tabular)
    public static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    public static func heroDisplay(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
            .monospacedDigit()
    }

    public static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    public static func numeric(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
            .monospacedDigit()
    }

    public static func eyebrow(_ size: CGFloat = 10, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // Compatibility aliases
    public static func editorialSerif(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        display(size, weight: weight)
    }

    public static func serif(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        display(size, weight: weight)
    }

    public static func rounded(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        display(size, weight: weight)
    }

    public static func mono(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        eyebrow(size, weight: weight)
    }
}

// MARK: - Core Components

public struct IsleRule: View {
    public var opacity: Double = 0.12

    public init(opacity: Double = 0.12) {
        self.opacity = opacity
    }

    public var body: some View {
        Rectangle()
            .fill(Color.white.opacity(opacity))
            .frame(height: 0.5)
    }
}

public struct IsleSectionHeader: View {
    public let code: String
    public let title: String
    public var trailing: String? = nil

    public init(_ code: String, title: String, trailing: String? = nil) {
        self.code = code
        self.title = title
        self.trailing = trailing
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(code.uppercased())
                    .font(IsleTheme.eyebrow(10, weight: .bold))
                    .foregroundStyle(IsleTheme.skyCyan.opacity(0.9))
                    .tracking(1.5)
                Spacer()
                if let trailing {
                    Text(trailing)
                        .font(IsleTheme.numeric(11, weight: .medium))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
            }
            if !title.isEmpty {
                Text(title)
                    .font(IsleTheme.display(18, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
            }
        }
    }
}

public struct IsleUnderlineTabs<Item: Identifiable & Hashable>: View where Item: RawRepresentable, Item.RawValue == String {
    public let items: [Item]
    @Binding public var selection: Item
    public var accentColor: Color

    public init(
        items: [Item],
        selection: Binding<Item>,
        accentColor: Color = IsleTheme.dawnAmber
    ) {
        self.items = items
        self._selection = selection
        self.accentColor = accentColor
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(items) { item in
                    let isSelected = selection == item
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selection = item
                        }
                    } label: {
                        VStack(spacing: 8) {
                            Text(item.rawValue)
                                .font(IsleTheme.display(13, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? IsleTheme.foamIvory : IsleTheme.mistSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Rectangle()
                                .fill(isSelected ? accentColor : Color.clear)
                                .frame(height: 2.0)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            IsleRule()
        }
    }
}

public struct IsleCard<Content: View>: View {
    private let padding: CGFloat
    private let borderColor: Color
    private let backgroundColor: Color
    private let content: () -> Content

    public init(
        padding: CGFloat = 16,
        borderColor: Color = IsleTheme.hairline,
        backgroundColor: Color = IsleTheme.islandSurface,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.padding = padding
        self.borderColor = borderColor
        self.backgroundColor = backgroundColor
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.7)
            )
    }
}

public struct IsleActionButtonStyle: ButtonStyle {
    public let fill: Color
    public let foreground: Color

    public init(
        fill: Color = IsleTheme.dawnAmber,
        foreground: Color = IsleTheme.deepOceanSlate
    ) {
        self.fill = fill
        self.foreground = foreground
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(IsleTheme.display(15, weight: .bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fill.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.6)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

public struct IsleSecondaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(IsleTheme.display(14, weight: .semibold))
            .foregroundStyle(IsleTheme.foamIvory)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(IsleTheme.elevatedDeck.opacity(configuration.isPressed ? 0.7 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(IsleTheme.hairline, lineWidth: 0.7)
            )
    }
}

public struct MonitoredAppMonogramBadge: View {
    public let name: String
    public let isEnabled: Bool

    public init(name: String, isEnabled: Bool) {
        self.name = name
        self.isEnabled = isEnabled
    }

    private var monogram: String {
        let lower = name.lowercased()
        if lower.contains("facebook") { return "FB" }
        if lower.contains("instagram") { return "IG" }
        if lower.contains("youtube") { return "YT" }
        if lower.contains("tiktok") { return "TT" }
        if lower.contains("threads") { return "TH" }
        if lower.contains("line") { return "LN" }
        if lower.contains("discord") { return "DC" }
        if lower.contains("reddit") { return "RD" }
        if lower.contains("netflix") { return "NF" }
        if lower.contains("twitter") || lower == "x" { return "X" }
        let stripped = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(stripped.prefix(2)).uppercased()
    }

    public var body: some View {
        Text(monogram)
            .font(IsleTheme.eyebrow(12, weight: .bold))
            .foregroundStyle(isEnabled ? IsleTheme.foamIvory : IsleTheme.mistSecondary)
            .frame(width: 34, height: 34)
            .background(IsleTheme.elevatedDeck)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(
                        isEnabled ? IsleTheme.dawnAmber.opacity(0.45) : IsleTheme.hairline,
                        lineWidth: 0.8
                    )
            )
    }
}

public struct StatusLED: View {
    public let color: Color
    public let pulsing: Bool
    public var size: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(color: Color, pulsing: Bool = true, size: CGFloat = 8) {
        self.color = color
        self.pulsing = pulsing
        self.size = size
    }

    public var body: some View {
        ZStack {
            if pulsing && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let wave = 0.5 + 0.5 * sin(t * (.pi / 1.1))
                    let scale = 0.78 + 0.44 * wave
                    let opacity = 0.62 - 0.44 * wave
                    Circle()
                        .fill(color.opacity(opacity))
                        .frame(width: size * 2.1, height: size * 2.1)
                        .scaleEffect(scale)
                }
            } else if pulsing {
                Circle()
                    .fill(color.opacity(0.30))
                    .frame(width: size * 2.1, height: size * 2.1)
            }
            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .shadow(color: color.opacity(0.6), radius: 4)
        }
        .frame(width: size * 2.4, height: size * 2.4)
    }
}

public struct OscilloscopeView: View {
    public let level: Float
    public let barCount: Int
    public let color: Color
    public let active: Bool

    public init(
        level: Float,
        barCount: Int = 28,
        color: Color = IsleTheme.dawnAmber,
        active: Bool = true
    ) {
        self.level = level
        self.barCount = barCount
        self.color = color
        self.active = active
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<barCount, id: \.self) { idx in
                    let normX = Double(idx) / Double(max(1, barCount - 1))
                    let envelope = sin(normX * .pi)
                    let wave = abs(sin(time * 9.0 + Double(idx) * 0.55)) * 0.55
                        + abs(cos(time * 5.2 - Double(idx) * 0.3)) * 0.45
                    let amp = active ? max(0.14, Double(level) * wave * (0.4 + 0.6 * envelope)) : 0.12
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(amp > 0.68 ? IsleTheme.dawnAmber : color)
                        .frame(maxWidth: .infinity)
                        .frame(height: max(4, amp * 42))
                }
            }
            .frame(height: 44)
        }
    }
}

// Compatibility View Aliases for ported defensive screens
public struct VernierDialView: View {
    public let progress: Double
    public let centerValue: String
    public let centerCaption: String
    public let accentColor: Color
    public var size: CGFloat = 176

    public init(
        progress: Double,
        centerValue: String,
        centerCaption: String,
        accentColor: Color = IsleTheme.islandMint,
        size: CGFloat = 176
    ) {
        self.progress = max(0.0, min(1.0, progress))
        self.centerValue = centerValue
        self.centerCaption = centerCaption
        self.accentColor = accentColor
        self.size = size
    }

    public var body: some View {
        ZStack {
            ForEach(0..<48, id: \.self) { index in
                let isMajor = index % 4 == 0
                Rectangle()
                    .fill(Double(index) / 48.0 <= progress ? accentColor : IsleTheme.hairline)
                    .frame(width: isMajor ? 2.0 : 1.0, height: isMajor ? 10 : 5)
                    .offset(y: -(size / 2) + 8)
                    .rotationEffect(.degrees(Double(index) * (360.0 / 48.0)))
            }

            Circle()
                .stroke(IsleTheme.hairline, lineWidth: 4.5)
                .frame(width: size - 34, height: size - 34)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                )
                .frame(width: size - 34, height: size - 34)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: progress)

            VStack(spacing: 4) {
                Text(centerValue)
                    .font(IsleTheme.heroDisplay(34, weight: .bold))
                    .foregroundStyle(IsleTheme.foamIvory)
                    .contentTransition(.numericText())
                Text(centerCaption)
                    .font(IsleTheme.eyebrow(10, weight: .bold))
                    .foregroundStyle(IsleTheme.mistSecondary)
                    .tracking(1.2)
            }
        }
        .frame(width: size, height: size)
    }
}

public typealias EditorialRule = IsleRule
public typealias EditorialSectionHeader = IsleSectionHeader
public typealias ReelSectionHeader = IsleSectionHeader
public typealias EditorialUnderlineTabs<Item: Identifiable & Hashable> = IsleUnderlineTabs<Item> where Item: RawRepresentable, Item.RawValue == String
public typealias CelluloidCard<Content: View> = IsleCard<Content>
public typealias CinemaActionButtonStyle = IsleActionButtonStyle

public extension View {
    @ViewBuilder
    func isleScrollEdgeSafe() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self
                .scrollEdgeEffectStyle(.soft, for: .bottom)
                .safeAreaPadding(.bottom, 24)
        } else {
            self.safeAreaPadding(.bottom, 24)
        }
        #else
        self.safeAreaPadding(.bottom, 24)
        #endif
    }

    func cinemaScrollEdgeSafe() -> some View {
        isleScrollEdgeSafe()
    }
}
