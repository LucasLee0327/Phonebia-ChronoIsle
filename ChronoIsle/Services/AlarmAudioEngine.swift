import AVFoundation
import Foundation
import MediaPlayer
import Observation
import UIKit

@MainActor
@Observable
public final class AlarmAudioEngine {
    public static let shared = AlarmAudioEngine()

    public private(set) var isPlaying: Bool = false
    public private(set) var isPreviewing: Bool = false
    public private(set) var currentMeterLevel: Float = 0.0
    public private(set) var isHeadphoneConnected: Bool = false
    public private(set) var activeProfile: AlarmSoundProfile?
    public private(set) var activeCustomSoundID: UUID?

    private var player: AVAudioPlayer?
    private var playerDelegate: AudioPlaybackDelegate?
    private var speechSynthesizer: AVSpeechSynthesizer?
    private var voiceLoopTimer: Timer?
    private var customPauseTimer: Timer?
    private var meterTimer: Timer?
    private var previewStopTimer: Timer?
    private var cachedWAV: [AlarmSoundProfile: Data] = [:]

    private var currentAlarmSettings: AlarmSettings?
    private var lastPlayedCustomID: UUID?

    private var savedOriginalSystemVolume: Float?
    private var didBoostSystemVolume: Bool = false
    private var volumeView: MPVolumeView?
    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?

    public init() {
        refreshHeadphoneStatus()
        observeAudioSession()
    }

    // MARK: - Public Controls

    public func startAlarm(settings: AlarmSettings, appName: String, interruptOtherAudio: Bool = false) {
        // 重新響鈴時沿用第一次記下的原始音量；先還原再調高會因為系統非同步生效而變小聲。
        let originalVolume = didBoostSystemVolume ? savedOriginalSystemVolume : nil
        stop(restoreVolume: false, deactivateSession: false)
        isPlaying = true
        isPreviewing = false
        currentAlarmSettings = settings
        activeProfile = settings.soundProfile
        activeCustomSoundID = settings.selectedCustomSoundID

        configureAudioSession(bypassSilentSwitch: settings.bypassSilentSwitch, interruptOtherAudio: interruptOtherAudio)
        refreshHeadphoneStatus()

        let effectiveTarget = computeEffectiveVolume(settings: settings)
        if let originalVolume {
            if settings.boostSystemVolume {
                savedOriginalSystemVolume = originalVolume
                didBoostSystemVolume = true
                setSystemVolume(max(originalVolume, effectiveTarget))
            } else {
                setSystemVolume(originalVolume)
            }
        } else if settings.boostSystemVolume {
            boostSystemVolumeIfNeeded(targetVolume: effectiveTarget)
        }

        switch settings.soundProfile {
        case .voiceReminder:
            startVoiceReminderLoop(appName: appName, volume: effectiveTarget)
        case .customAudio:
            if let item = pickNextCustomSound(settings: settings, avoiding: nil),
               startCustomClipWithPauseLoop(item: item, settings: settings, targetVolume: effectiveTarget, rampUpSeconds: settings.rampUpSeconds) {
                break
            }
            startWAVLoop(profile: .classicAlarm, targetVolume: effectiveTarget, rampUpSeconds: settings.rampUpSeconds)
        default:
            startWAVLoop(profile: settings.soundProfile, targetVolume: effectiveTarget, rampUpSeconds: settings.rampUpSeconds)
        }

        startMetering()
    }

    public func preview(profile: AlarmSoundProfile, settings: AlarmSettings, duration: TimeInterval = 3.0) {
        stop()
        isPlaying = true
        isPreviewing = true
        currentAlarmSettings = settings
        activeProfile = profile
        activeCustomSoundID = nil

        configureAudioSession(bypassSilentSwitch: settings.bypassSilentSwitch)
        refreshHeadphoneStatus()

        let effectiveTarget = computeEffectiveVolume(settings: settings)
        if profile == .voiceReminder {
            startVoiceReminderLoop(appName: "示範 App", volume: effectiveTarget)
        } else {
            startWAVLoop(profile: profile, targetVolume: effectiveTarget, rampUpSeconds: 0.3)
        }
        startMetering()

        previewStopTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stop(restoreVolume: false)
            }
        }
    }

    public func previewCustomSound(_ item: CustomSoundItem, settings: AlarmSettings, duration: TimeInterval = 8.0) {
        stop()
        isPlaying = true
        isPreviewing = true
        currentAlarmSettings = settings
        activeProfile = .customAudio
        activeCustomSoundID = item.id

        configureAudioSession(bypassSilentSwitch: settings.bypassSilentSwitch)
        refreshHeadphoneStatus()

        let effectiveTarget = computeEffectiveVolume(settings: settings)
        let started = startCustomClipSinglePass(item: item, targetVolume: effectiveTarget, rampUpSeconds: 0.2) { [weak self] in
            self?.stop(restoreVolume: false)
        }
        if !started {
            stop(restoreVolume: false)
            return
        }
        startMetering()

        previewStopTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stop(restoreVolume: false)
            }
        }
    }

    public func stop(restoreVolume: Bool = true, deactivateSession: Bool = true) {
        previewStopTimer?.invalidate()
        previewStopTimer = nil

        customPauseTimer?.invalidate()
        customPauseTimer = nil

        meterTimer?.invalidate()
        meterTimer = nil

        voiceLoopTimer?.invalidate()
        voiceLoopTimer = nil

        player?.delegate = nil
        player?.stop()
        player = nil
        playerDelegate = nil

        speechSynthesizer?.stopSpeaking(at: .immediate)
        speechSynthesizer = nil

        isPlaying = false
        isPreviewing = false
        currentMeterLevel = 0.0
        activeProfile = nil
        activeCustomSoundID = nil
        currentAlarmSettings = nil
        lastPlayedCustomID = nil

        if restoreVolume && didBoostSystemVolume, let original = savedOriginalSystemVolume {
            setSystemVolume(original)
        }
        savedOriginalSystemVolume = nil
        didBoostSystemVolume = false

        if deactivateSession {
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    // MARK: - Audio Session & Route Safety

    public func refreshHeadphoneStatus() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let headphonePorts: Set<AVAudioSession.Port> = [
            .headphones,
            .bluetoothA2DP,
            .bluetoothHFP,
            .bluetoothLE,
            .usbAudio
        ]
        isHeadphoneConnected = outputs.contains { headphonePorts.contains($0.portType) }
    }

    private func configureAudioSession(bypassSilentSwitch: Bool, interruptOtherAudio: Bool = false) {
        let session = AVAudioSession.sharedInstance()
        do {
            let category: AVAudioSession.Category = bypassSilentSwitch ? .playback : .ambient
            let options: AVAudioSession.CategoryOptions = bypassSilentSwitch ? (interruptOtherAudio ? [] : [.duckOthers]) : []
            try session.setCategory(category, mode: .default, options: options)
            try session.setActive(true)
        } catch {
            // Audio session fallback stays non-fatal on simulator/restricted hardware
        }
    }

    private func computeEffectiveVolume(settings: AlarmSettings) -> Float {
        var vol = max(0.1, min(1.0, settings.alarmVolume))
        if settings.headphoneSafetyCap && isHeadphoneConnected {
            vol = min(vol, 0.55)
        }
        return vol
    }

    private func pickNextCustomSound(settings: AlarmSettings, avoiding previousID: UUID?) -> CustomSoundItem? {
        let sounds = PhonebiaStore.shared.state.customSounds.filter {
            FileManager.default.fileExists(atPath: CustomAudioRecorder.fileURL(for: $0).path)
        }
        guard !sounds.isEmpty else { return nil }

        if settings.customSoundShuffleEnabled {
            if let previousID, sounds.count > 1 {
                let candidates = sounds.filter { $0.id != previousID }
                if let picked = candidates.randomElement() {
                    return picked
                }
            }
            return sounds.randomElement()
        } else {
            if let id = settings.selectedCustomSoundID,
               let match = sounds.first(where: { $0.id == id }) {
                return match
            }
            return sounds.first
        }
    }

    // MARK: - Playback Implementations

    private func startCustomClipWithPauseLoop(
        item: CustomSoundItem,
        settings: AlarmSettings,
        targetVolume: Float,
        rampUpSeconds: Double
    ) -> Bool {
        lastPlayedCustomID = item.id
        activeCustomSoundID = item.id

        return startCustomClipSinglePass(item: item, targetVolume: targetVolume, rampUpSeconds: rampUpSeconds) { [weak self] in
            guard let self, self.isPlaying, !self.isPreviewing, let activeSettings = self.currentAlarmSettings else { return }
            let pause = max(0.0, activeSettings.customLoopPauseSeconds)
            self.customPauseTimer?.invalidate()
            self.customPauseTimer = Timer.scheduledTimer(withTimeInterval: max(0.05, pause), repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.isPlaying, !self.isPreviewing, let cfg = self.currentAlarmSettings else { return }
                    let vol = self.computeEffectiveVolume(settings: cfg)
                    let nextItem = self.pickNextCustomSound(settings: cfg, avoiding: self.lastPlayedCustomID)
                    let started = nextItem.map {
                        self.startCustomClipWithPauseLoop(item: $0, settings: cfg, targetVolume: vol, rampUpSeconds: 0.0)
                    } ?? false
                    if !started {
                        // 檔案不見或壞掉時改播內建鈴聲，不能讓警報無聲中斷。
                        self.startWAVLoop(profile: .classicAlarm, targetVolume: vol, rampUpSeconds: 0.0)
                    }
                }
            }
        }
    }

    private func startCustomClipSinglePass(
        item: CustomSoundItem,
        targetVolume: Float,
        rampUpSeconds: Double,
        onFinish: @escaping @MainActor () -> Void
    ) -> Bool {
        let url = CustomAudioRecorder.fileURL(for: item)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return false
        }
        do {
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            let delegate = AudioPlaybackDelegate {
                Task { @MainActor in
                    onFinish()
                }
            }
            audioPlayer.delegate = delegate
            audioPlayer.numberOfLoops = 0
            audioPlayer.isMeteringEnabled = true
            audioPlayer.prepareToPlay()

            if rampUpSeconds > 0.05 {
                audioPlayer.volume = 0.08
                audioPlayer.play()
                audioPlayer.setVolume(targetVolume, fadeDuration: rampUpSeconds)
            } else {
                audioPlayer.volume = targetVolume
                audioPlayer.play()
            }
            self.playerDelegate = delegate
            self.player = audioPlayer
            return true
        } catch {
            return false
        }
    }

    private func startWAVLoop(profile: AlarmSoundProfile, targetVolume: Float, rampUpSeconds: Double) {
        let wavData: Data
        if let cached = cachedWAV[profile] {
            wavData = cached
        } else {
            wavData = AlarmWaveSynthesizer.makeWAVData(for: profile)
            cachedWAV[profile] = wavData
        }

        do {
            let audioPlayer = try AVAudioPlayer(data: wavData)
            audioPlayer.numberOfLoops = -1
            audioPlayer.isMeteringEnabled = true
            audioPlayer.prepareToPlay()

            if rampUpSeconds > 0.05 {
                audioPlayer.volume = 0.08
                audioPlayer.play()
                audioPlayer.setVolume(targetVolume, fadeDuration: rampUpSeconds)
            } else {
                audioPlayer.volume = targetVolume
                audioPlayer.play()
            }
            self.player = audioPlayer
        } catch {
            isPlaying = false
        }
    }

    private func startVoiceReminderLoop(appName: String, volume: Float) {
        let chimeData: Data
        if let cached = cachedWAV[.voiceReminder] {
            chimeData = cached
        } else {
            chimeData = AlarmWaveSynthesizer.makeWAVData(for: .voiceReminder)
            cachedWAV[.voiceReminder] = chimeData
        }

        let synth = AVSpeechSynthesizer()
        self.speechSynthesizer = synth

        let speakOnce = { [weak self, weak synth] in
            guard let self, let synth, self.isPlaying else { return }
            if let chimePlayer = try? AVAudioPlayer(data: chimeData) {
                chimePlayer.volume = volume
                chimePlayer.isMeteringEnabled = true
                chimePlayer.play()
                self.player = chimePlayer
            }

            let message = "現在是非開放時段。請放下手機，關閉 \(appName)，回到你原本要做的事。"
            let utterance = AVSpeechUtterance(string: message)
            utterance.voice = AVSpeechSynthesisVoice(language: "zh-TW")
            utterance.rate = 0.49
            utterance.pitchMultiplier = 0.96
            utterance.volume = volume
            synth.speak(utterance)
        }

        speakOnce()
        voiceLoopTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            Task { @MainActor in
                speakOnce()
            }
        }
    }

    private func startMetering() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let player = self.player, player.isPlaying {
                    player.updateMeters()
                    let db = player.averagePower(forChannel: 0)
                    let linear = max(0.0, min(1.0, pow(10.0, db / 20.0) * 1.4))
                    self.currentMeterLevel = linear
                } else if self.speechSynthesizer?.isSpeaking == true {
                    self.currentMeterLevel = Float.random(in: 0.35...0.75)
                } else {
                    self.currentMeterLevel = 0.0
                }
            }
        }
    }

    // MARK: - System Volume Booster & Restorer

    private func boostSystemVolumeIfNeeded(targetVolume: Float) {
        let currentOutput = AVAudioSession.sharedInstance().outputVolume
        if currentOutput < targetVolume {
            savedOriginalSystemVolume = currentOutput
            didBoostSystemVolume = true
            setSystemVolume(targetVolume)
        }
    }

    private func setSystemVolume(_ value: Float) {
        let clamped = max(0.0, min(1.0, value))
        let view: MPVolumeView
        if let existing = volumeView {
            view = existing
        } else {
            let v = MPVolumeView(frame: CGRect(x: -1000, y: -1000, width: 1, height: 1))
            v.isHidden = true
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first {
                window.addSubview(v)
            }
            volumeView = v
            view = v
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            for subview in view.subviews {
                if let slider = subview as? UISlider {
                    slider.setValue(clamped, animated: false)
                    slider.sendActions(for: .valueChanged)
                    break
                }
            }
        }
    }

    // MARK: - Observers

    private func observeAudioSession() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let userInfo = notification.userInfo,
                  let typeVal = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else {
                return
            }
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying, !self.isPreviewing else { return }
                if type == .ended {
                    try? AVAudioSession.sharedInstance().setActive(true)
                    self.player?.play()
                }
            }
        }

        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasConnected = self.isHeadphoneConnected
                self.refreshHeadphoneStatus()
                // 響鈴途中才接上耳機，也要立刻套用耳機音量上限。
                if self.isHeadphoneConnected, !wasConnected, self.isPlaying, let settings = self.currentAlarmSettings {
                    self.player?.setVolume(self.computeEffectiveVolume(settings: settings), fadeDuration: 0.1)
                }
            }
        }
    }
}

private final class AudioPlaybackDelegate: NSObject, AVAudioPlayerDelegate {
    private let onDidFinish: @Sendable () -> Void

    init(onDidFinish: @escaping @Sendable () -> Void) {
        self.onDidFinish = onDidFinish
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onDidFinish()
    }
}
