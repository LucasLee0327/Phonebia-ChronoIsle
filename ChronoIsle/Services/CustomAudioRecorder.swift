import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
public final class CustomAudioRecorder {
    public static let shared = CustomAudioRecorder()

    public private(set) var isRecording: Bool = false
    public private(set) var elapsedSeconds: TimeInterval = 0
    public private(set) var inputLevel: Float = 0
    public private(set) var permissionDenied: Bool = false
    public private(set) var errorMessage: String?

    private var recorder: AVAudioRecorder?
    private var pendingRecordingURL: URL?
    private var meterTimer: Timer?

    private init() {}

    // MARK: - Storage Paths

    public static func customSoundsDirectory() -> URL {
        AppGroupContainer.subdirectory(named: "CustomSounds")
    }

    public static func fileURL(for item: CustomSoundItem) -> URL {
        customSoundsDirectory().appendingPathComponent(item.fileName)
    }

    public static func deleteFile(for item: CustomSoundItem) {
        let url = fileURL(for: item)
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: - In-App Voice Recording

    public func startRecording() async {
        errorMessage = nil
        permissionDenied = false

        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            permissionDenied = true
            return
        }

        cancelRecording()

        let fileName = "rec_\(UUID().uuidString).m4a"
        let destination = Self.customSoundsDirectory().appendingPathComponent(fileName)

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let rec = try AVAudioRecorder(url: destination, settings: settings)
            rec.isMeteringEnabled = true
            rec.prepareToRecord()
            guard rec.record() else {
                errorMessage = "無法啟動麥克風錄音。"
                return
            }

            self.recorder = rec
            self.pendingRecordingURL = destination
            self.isRecording = true
            self.elapsedSeconds = 0
            self.inputLevel = 0
            startMetering()
        } catch {
            errorMessage = "錄音初始化失敗：\(error.localizedDescription)"
            try? session.setActive(false)
        }
    }

    public func stopAndSave(name: String) -> CustomSoundItem? {
        meterTimer?.invalidate()
        meterTimer = nil

        let finalDuration = max(1.0, recorder?.currentTime ?? elapsedSeconds)
        recorder?.stop()
        recorder = nil
        isRecording = false
        inputLevel = 0

        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])

        guard let url = pendingRecordingURL else { return nil }
        pendingRecordingURL = nil

        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = cleanName.isEmpty ? "我的自訂提醒錄音" : cleanName

        return CustomSoundItem(
            name: displayName,
            fileName: url.lastPathComponent,
            source: .recorded,
            durationSeconds: finalDuration
        )
    }

    public func cancelRecording() {
        meterTimer?.invalidate()
        meterTimer = nil
        recorder?.stop()
        recorder = nil
        isRecording = false
        elapsedSeconds = 0
        inputLevel = 0

        if let url = pendingRecordingURL {
            try? FileManager.default.removeItem(at: url)
            pendingRecordingURL = nil
        }
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    // MARK: - Audio File Importer

    public func importAudioFile(from securityScopedURL: URL) throws -> CustomSoundItem {
        let accessed = securityScopedURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                securityScopedURL.stopAccessingSecurityScopedResource()
            }
        }

        let ext = securityScopedURL.pathExtension.isEmpty ? "m4a" : securityScopedURL.pathExtension.lowercased()
        let fileName = "imp_\(UUID().uuidString).\(ext)"
        let destination = Self.customSoundsDirectory().appendingPathComponent(fileName)

        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: securityScopedURL, to: destination)

        let player: AVAudioPlayer
        do {
            player = try AVAudioPlayer(contentsOf: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
        let duration = max(1.0, player.duration)
        let baseName = securityScopedURL.deletingPathExtension().lastPathComponent
        let cleanName = baseName.trimmingCharacters(in: .whitespacesAndNewlines)

        return CustomSoundItem(
            name: cleanName.isEmpty ? "匯入音效" : cleanName,
            fileName: fileName,
            source: .imported,
            durationSeconds: duration
        )
    }

    // MARK: - Metering

    private func startMetering() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let rec = self.recorder, rec.isRecording else { return }
                rec.updateMeters()
                self.elapsedSeconds = rec.currentTime
                let db = rec.averagePower(forChannel: 0)
                let linear = max(0.0, min(1.0, pow(10.0, db / 20.0) * 1.6))
                self.inputLevel = linear
            }
        }
    }
}
