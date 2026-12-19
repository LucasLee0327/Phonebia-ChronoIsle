import Foundation

/// Pure Swift DSP engine generating gapless 44.1 kHz 16-bit mono PCM WAV data in memory.
/// Standard profiles break thumb autopilot without triggering EAS/civil-defense panic;
/// extreme profiles are gated behind explicit user opt-in and risk confirmation.
public enum AlarmWaveSynthesizer {
    public static let sampleRate: Double = 44_100.0

    public static func makeWAVData(for profile: AlarmSoundProfile) -> Data {
        let resolved: AlarmSoundProfile = (profile == .customAudio) ? .classicAlarm : profile

        let durationSeconds: Double
        switch resolved {
        case .classicAlarm: durationSeconds = 1.4
        case .firmChime: durationSeconds = 1.6
        case .marimbaPulse: durationSeconds = 1.2
        case .retroArcade: durationSeconds = 1.2
        case .voiceReminder, .customAudio: durationSeconds = 0.85
        case .extremeKlaxon: durationSeconds = 1.6
        case .extremeSharpBeep: durationSeconds = 1.4
        }

        let totalSamples = Int(sampleRate * durationSeconds)
        var samples = [Int16](repeating: 0, count: totalSamples)

        for i in 0..<totalSamples {
            let t = Double(i) / sampleRate
            let value = sampleValue(for: resolved, at: t, duration: durationSeconds)
            let clamped = max(-0.95, min(0.95, value))
            samples[i] = Int16(clamped * 32767.0)
        }

        return encodePCM16WAV(samples: samples, sampleRate: Int(sampleRate))
    }

    /// Generates an inaudible, non-zero-PCM 1.0s WAV loop (~-84 dB dither) so iOS keeps the
    /// `.mixWithOthers` background audio session alive until an active emergency pass expires.
    public static func makeKeepAliveWAVData() -> Data {
        let keepAliveSampleRate = 16_000
        var samples = [Int16](repeating: 0, count: keepAliveSampleRate)
        for i in 0..<keepAliveSampleRate {
            samples[i] = (i % 2 == 0) ? 2 : -2
        }
        return encodePCM16WAV(samples: samples, sampleRate: keepAliveSampleRate)
    }

    private static func sampleValue(for profile: AlarmSoundProfile, at t: Double, duration: Double) -> Double {
        switch profile {
        case .classicAlarm:
            let slots = [(0.02, 0.45), (0.58, 1.02)]
            var env = 0.0
            for (s, e) in slots where t >= s && t <= e {
                let local = t - s
                let strikeCycle = local.truncatingRemainder(dividingBy: 1.0 / 16.0)
                let strike = exp(-strikeCycle * 34.0)
                env = max(env, smoothGate(t: t, start: s, end: e, fade: 0.015) * strike)
            }
            guard env > 0 else { return 0 }
            let bell = sin(2.0 * .pi * 1480.0 * t)
                + 0.55 * sin(2.0 * .pi * 2218.0 * t)
                + 0.25 * sin(2.0 * .pi * 2960.0 * t)
            return env * 0.48 * bell

        case .firmChime:
            let notes: [(start: Double, end: Double, freq: Double)] = [
                (0.02, 0.65, 440.0),
                (0.32, 1.25, 659.25)
            ]
            var mix = 0.0
            for n in notes where t >= n.start && t <= n.end {
                let local = t - n.start
                let gate = smoothGate(t: t, start: n.start, end: n.end, fade: 0.02)
                let decay = exp(-local * 2.8)
                let tone = sin(2.0 * .pi * n.freq * t) + 0.35 * sin(2.0 * .pi * (n.freq * 2.0) * t)
                mix += gate * decay * 0.50 * tone
            }
            return mix

        case .marimbaPulse:
            let notes: [(start: Double, end: Double, freq: Double)] = [
                (0.02, 0.35, 523.25),
                (0.32, 0.65, 783.99),
                (0.64, 1.05, 659.25)
            ]
            var mix = 0.0
            for n in notes where t >= n.start && t <= n.end {
                let local = t - n.start
                let gate = smoothGate(t: t, start: n.start, end: n.end, fade: 0.008)
                let decay = exp(-local * 9.0)
                let body = sin(2.0 * .pi * n.freq * t) + 0.22 * sin(2.0 * .pi * (n.freq * 3.98) * t) * exp(-local * 22.0)
                mix += gate * decay * 0.65 * body
            }
            return mix

        case .retroArcade:
            let notes: [(start: Double, end: Double, freq: Double)] = [
                (0.02, 0.22, 587.33),
                (0.24, 0.44, 523.25),
                (0.46, 0.66, 493.88),
                (0.68, 1.02, 392.00)
            ]
            var mix = 0.0
            for n in notes where t >= n.start && t <= n.end {
                let gate = smoothGate(t: t, start: n.start, end: n.end, fade: 0.01)
                let sq = sin(2.0 * .pi * n.freq * t) + 0.28 * sin(2.0 * .pi * (n.freq * 3.0) * t)
                mix += gate * 0.42 * sq
            }
            return mix

        case .voiceReminder, .customAudio:
            let env = smoothGate(t: t, start: 0.02, end: min(duration, 0.70), fade: 0.02) * exp(-t * 3.8)
            let freq = t < 0.24 ? 392.0 : 587.33
            let tone = sin(2.0 * .pi * freq * t) + 0.25 * sin(2.0 * .pi * (freq * 2.0) * t)
            return env * 0.50 * tone

        case .extremeKlaxon:
            let localT = t.truncatingRemainder(dividingBy: 0.8)
            let gate = smoothGate(t: localT, start: 0.0, end: 0.60, fade: 0.015)
            guard gate > 0 else { return 0 }
            let sweep = 720.0 + 260.0 * (localT / 0.60)
            let fund = sin(2.0 * .pi * sweep * t)
            let harm2 = 0.45 * sin(2.0 * .pi * (sweep * 1.5) * t)
            let harm3 = 0.25 * sin(2.0 * .pi * (sweep * 2.0) * t)
            return gate * 0.65 * tanhClip(fund + harm2 + harm3)

        case .extremeSharpBeep:
            let beeps = [(0.02, 0.14), (0.20, 0.32), (0.38, 0.54)]
            var env = 0.0
            for (s, e) in beeps {
                env = max(env, smoothGate(t: t, start: s, end: e, fade: 0.006))
            }
            guard env > 0 else { return 0 }
            let tone = sin(2.0 * .pi * 2200.0 * t) + 0.25 * sin(2.0 * .pi * 4400.0 * t)
            return env * 0.60 * tone
        }
    }

    private static func smoothGate(t: Double, start: Double, end: Double, fade: Double) -> Double {
        if t < start || t > end { return 0.0 }
        let rise = min(1.0, (t - start) / fade)
        let fall = min(1.0, (end - t) / fade)
        return min(rise, fall)
    }

    private static func tanhClip(_ x: Double) -> Double {
        let e2x = exp(2.0 * max(-10.0, min(10.0, x)))
        return (e2x - 1.0) / (e2x + 1.0)
    }

    public static func encodePCM16WAV(samples: [Int16], sampleRate: Int) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate * Int(numChannels) * Int(bitsPerSample / 8))
        let blockAlign = UInt16(numChannels * (bitsPerSample / 8))
        let dataSize = UInt32(samples.count * 2)
        let chunkSize = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        data.append(contentsOf: "RIFF".utf8)
        data.appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        data.appendLE(UInt32(16))
        data.appendLE(UInt16(1))
        data.appendLE(numChannels)
        data.appendLE(UInt32(sampleRate))
        data.appendLE(byteRate)
        data.appendLE(blockAlign)
        data.appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        data.appendLE(dataSize)

        samples.withUnsafeBytes { rawBuffer in
            data.append(contentsOf: rawBuffer)
        }
        return data
    }
}

private extension Data {
    mutating func appendLE(_ value: UInt16) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }

    mutating func appendLE(_ value: UInt32) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }
}
