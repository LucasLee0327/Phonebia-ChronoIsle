import AVFoundation
import Foundation

public struct QuietHoursConfig: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var startMinute: Int
    public var endMinute: Int

    public init(
        isEnabled: Bool = true,
        startMinute: Int = 23 * 60,
        endMinute: Int = 7 * 60
    ) {
        self.isEnabled = isEnabled
        self.startMinute = max(0, min(1439, startMinute))
        self.endMinute = max(0, min(1439, endMinute))
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = QuietHoursConfig()
        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? defaults.isEnabled
        let rawStart = try container.decodeIfPresent(Int.self, forKey: .startMinute) ?? defaults.startMinute
        let rawEnd = try container.decodeIfPresent(Int.self, forKey: .endMinute) ?? defaults.endMinute
        self.startMinute = max(0, min(1439, rawStart))
        self.endMinute = max(0, min(1439, rawEnd))
    }

    public func contains(date: Date, calendar: Calendar = .current) -> Bool {
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        let minuteOfDay = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        if startMinute == endMinute {
            return true
        }
        if startMinute < endMinute {
            return minuteOfDay >= startMinute && minuteOfDay < endMinute
        }
        // Cross-midnight window (e.g., 23:00 -> 07:00)
        return minuteOfDay >= startMinute || minuteOfDay < endMinute
    }
}

public enum DetonationOutputMode: Equatable, Hashable, Sendable {
    case acousticAndVisual
    case silentMaxHapticAndFlash(reason: String)

    public var isSilentHapticOnly: Bool {
        if case .silentMaxHapticAndFlash = self {
            return true
        }
        return false
    }

    public var statusReason: String? {
        if case .silentMaxHapticAndFlash(let reason) = self {
            return reason
        }
        return nil
    }
}

public enum AudioRouteDetector {
    public static let privateAudioPorts: Set<AVAudioSession.Port> = [
        .headphones,
        .bluetoothA2DP,
        .bluetoothHFP,
        .bluetoothLE,
        .usbAudio
    ]

    public static func isPrivateAudioRoute(portTypes: [AVAudioSession.Port]) -> Bool {
        portTypes.contains { privateAudioPorts.contains($0) }
    }

    public static func isHeadphoneOrBluetoothConnected() -> Bool {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        return isPrivateAudioRoute(portTypes: outputs.map(\.portType))
    }

    public static func resolveDetonationMode(
        isHeadphoneConnected: Bool,
        headphoneAutoSilentHaptic: Bool,
        quietHours: QuietHoursConfig,
        meetingSilentUntil: Date? = nil,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> DetonationOutputMode {
        if let meetingSilentUntil, meetingSilentUntil > date {
            return .silentMaxHapticAndFlash(reason: "會議／靜音場合模式中，已切換最高強度觸覺＋視覺鎖定")
        }
        if headphoneAutoSilentHaptic && isHeadphoneConnected {
            return .silentMaxHapticAndFlash(reason: "偵測到耳機／藍牙，已切換最高強度觸覺＋螢幕警示")
        }
        if quietHours.isEnabled && quietHours.contains(date: date, calendar: calendar) {
            return .silentMaxHapticAndFlash(reason: "夜間靜音時段，已切換最高強度觸覺＋螢幕警示")
        }
        return .acousticAndVisual
    }
}
