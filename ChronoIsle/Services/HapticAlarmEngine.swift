import CoreHaptics
import Foundation
import UIKit

@MainActor
public final class HapticAlarmEngine {
    public static let shared = HapticAlarmEngine()

    private var engine: CHHapticEngine?
    private var pulseTimer: Timer?
    private var isRunning: Bool = false

    private init() {
        prepareEngineIfNeeded()
    }

    private func prepareEngineIfNeeded() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if engine == nil {
            do {
                let haptics = try CHHapticEngine()
                haptics.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.engine = nil
                    }
                }
                haptics.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in
                        try? self?.engine?.start()
                    }
                }
                self.engine = haptics
            } catch {
                self.engine = nil
            }
        }
        try? engine?.start()
    }

    public func startAlarmHaptics(profile: AlarmSoundProfile) {
        stop()
        isRunning = true
        prepareEngineIfNeeded()

        let interval: TimeInterval
        switch profile {
        case .classicAlarm: interval = 0.75
        case .firmChime: interval = 1.00
        case .marimbaPulse: interval = 0.65
        case .retroArcade: interval = 0.70
        case .voiceReminder, .customAudio: interval = 1.25
        case .extremeKlaxon, .extremeSharpBeep: interval = 0.65
        }

        firePulse(profile: profile)
        pulseTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning else { return }
                self.firePulse(profile: profile)
            }
        }
    }

    public func stop() {
        isRunning = false
        pulseTimer?.invalidate()
        pulseTimer = nil
    }

    private func firePulse(profile: AlarmSoundProfile) {
        // 來電或背景會讓引擎停掉並被清空，每次震動前先確保它還在。
        prepareEngineIfNeeded()
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine else {
            let fallback = UIImpactFeedbackGenerator(style: .medium)
            fallback.impactOccurred(intensity: 0.85)
            return
        }

        do {
            try engine.start()
            let events: [CHHapticEvent]
            switch profile {
            case .classicAlarm, .retroArcade:
                events = [
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.75)
                        ],
                        relativeTime: 0
                    ),
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.70)
                        ],
                        relativeTime: 0.18
                    )
                ]
            case .extremeKlaxon, .extremeSharpBeep:
                events = [
                    CHHapticEvent(
                        eventType: .hapticContinuous,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                        ],
                        relativeTime: 0,
                        duration: 0.38
                    )
                ]
            case .firmChime, .marimbaPulse, .voiceReminder, .customAudio:
                events = [
                    CHHapticEvent(
                        eventType: .hapticContinuous,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45)
                        ],
                        relativeTime: 0,
                        duration: 0.28
                    )
                ]
            }
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            let fallback = UIImpactFeedbackGenerator(style: .medium)
            fallback.impactOccurred(intensity: 0.85)
        }
    }

    // MARK: - Hardware Micro-Feedback

    public func playHardwareClick() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred(intensity: 0.7)
    }

    public func playSuccessPulse() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }

    public func playWarningBump() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.warning)
    }

    public func playClapperboardDoubleTap() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            let gen = UIImpactFeedbackGenerator(style: .heavy)
            gen.impactOccurred(intensity: 1.0)
            return
        }
        prepareEngineIfNeeded()
        guard let engine else {
            let gen = UIImpactFeedbackGenerator(style: .heavy)
            gen.impactOccurred(intensity: 1.0)
            return
        }
        do {
            try engine.start()
            let events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                    ],
                    relativeTime: 0.11
                )
            ]
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            let gen = UIImpactFeedbackGenerator(style: .heavy)
            gen.impactOccurred(intensity: 1.0)
        }
    }

    public func startMaxIntensitySilentHaptics() {
        stop()
        isRunning = true
        prepareEngineIfNeeded()

        fireMaxSilentPulse()
        pulseTimer = Timer.scheduledTimer(withTimeInterval: 0.70, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning else { return }
                self.fireMaxSilentPulse()
            }
        }
    }

    private func fireMaxSilentPulse() {
        // 來電或背景會讓引擎停掉並被清空，每次震動前先確保它還在。
        prepareEngineIfNeeded()
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine else {
            let fallback = UIImpactFeedbackGenerator(style: .heavy)
            fallback.impactOccurred(intensity: 1.0)
            return
        }
        do {
            try engine.start()
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ],
                relativeTime: 0,
                duration: 0.45
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            let fallback = UIImpactFeedbackGenerator(style: .heavy)
            fallback.impactOccurred(intensity: 1.0)
        }
    }
}
