import Foundation
import ImageIO
import UIKit

public struct DecodedGIFData {
    public let frames: [CGImage]
    public let frameDurations: [Double]
    public let totalDuration: Double
    public let firstImage: UIImage
}

@MainActor
public enum CustomMediaManager {
    private static var gifCache: [String: DecodedGIFData] = [:]

    public static func customMediaDirectory() -> URL {
        AppGroupContainer.subdirectory(named: "CustomMedia")
    }

    public static func fileURL(for item: CustomMediaItem) -> URL {
        customMediaDirectory().appendingPathComponent(item.fileName)
    }

    public static func deleteFile(for item: CustomMediaItem) {
        let prefix = "\(item.id.uuidString)_"
        gifCache = gifCache.filter { !$0.key.hasPrefix(prefix) }
        try? FileManager.default.removeItem(at: fileURL(for: item))
    }

    public static func saveMediaData(
        _ data: Data,
        suggestedName: String,
        fileExtension: String? = nil
    ) throws -> CustomMediaItem {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else {
            throw NSError(
                domain: "CustomMediaManager",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "無法辨識的圖片或 GIF 格式"]
            )
        }

        let isGIF = isGIFData(data)
        let ext: String
        if isGIF {
            ext = "gif"
        } else if let fileExtension, !fileExtension.isEmpty {
            ext = fileExtension.lowercased()
        } else {
            ext = "jpg"
        }

        let fileName = "media_\(UUID().uuidString).\(ext)"
        let destination = customMediaDirectory().appendingPathComponent(fileName)
        try data.write(to: destination, options: [.atomic])

        let cleanName = suggestedName.trimmingCharacters(in: .whitespacesAndNewlines)
        return CustomMediaItem(
            name: cleanName.isEmpty ? (isGIF ? "自訂動態 GIF" : "自訂提醒圖片") : cleanName,
            fileName: fileName,
            isGIF: isGIF
        )
    }

    public static func importMediaFile(from securityScopedURL: URL) throws -> CustomMediaItem {
        let accessed = securityScopedURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                securityScopedURL.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: securityScopedURL)
        let baseName = securityScopedURL.deletingPathExtension().lastPathComponent
        return try saveMediaData(
            data,
            suggestedName: baseName,
            fileExtension: securityScopedURL.pathExtension
        )
    }

    /// Loads upright static CGImage (respecting EXIF orientation) or decoded GIF frames with bounded pixel size.
    public static func loadGIFData(for item: CustomMediaItem, maxPixelSize: Int = 1280) -> DecodedGIFData? {
        let cacheKey = "\(item.id.uuidString)_\(maxPixelSize)"
        if let cached = gifCache[cacheKey] {
            return cached
        }

        let url = fileURL(for: item)
        guard let data = try? Data(contentsOf: url),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }

        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }

        // 長 GIF 全部解成大圖會吃掉數百 MB 而閃退，所以依張數把總量壓在約 96 MB 內。
        let frameBudget = Double(96 * 1_048_576) / 4.0 / Double(count)
        let boundedPixelSize = min(max(64, maxPixelSize), max(64, Int(frameBudget.squareRoot())))

        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: boundedPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]

        var frames: [CGImage] = []
        var durations: [Double] = []
        var totalDuration: Double = 0.0
        frames.reserveCapacity(count)
        durations.reserveCapacity(count)

        let effectiveCount = (item.isGIF || count > 1) ? count : 1
        for idx in 0..<effectiveCount {
            let cgImage = CGImageSourceCreateThumbnailAtIndex(source, idx, thumbOptions as CFDictionary)
                ?? CGImageSourceCreateImageAtIndex(source, idx, nil)
            guard let cgImage else { continue }
            let frameDuration = effectiveCount > 1 ? gifFrameDuration(source: source, index: idx) : 0.1
            frames.append(cgImage)
            durations.append(frameDuration)
            totalDuration += frameDuration
        }

        guard let firstFrame = frames.first else { return nil }
        let decoded = DecodedGIFData(
            frames: frames,
            frameDurations: durations,
            totalDuration: max(0.1, totalDuration),
            firstImage: UIImage(cgImage: firstFrame)
        )

        if gifCache.count >= 4 {
            gifCache.removeAll()
        }
        gifCache[cacheKey] = decoded
        return decoded
    }

    /// 要送給 Safari 封鎖頁的背景圖。沒開自訂背景時回傳 nil，封鎖頁會改用內建島嶼圖。
    public static func safariBackdrop(for state: PhonebiaState) -> Data? {
        guard state.alarmSettings.customBackdropEnabled,
              let item = state.alarmSettings.pickCustomMedia(from: state.customMedia),
              let data = try? Data(contentsOf: fileURL(for: item)) else { return nil }
        return compactJPEG(from: data)
    }

    /// 圖片是跟著同步網址傳過去的，所以要壓到很小；GIF 只取第一格。
    static func compactJPEG(from data: Data, maxBytes: Int = 30_000) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        for pixelSize in [900, 720, 540, 360, 200] {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: pixelSize,
                kCGImageSourceCreateThumbnailWithTransform: true
            ]
            guard let frame = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
            for quality in [0.6, 0.45, 0.3] {
                if let jpeg = UIImage(cgImage: frame).jpegData(compressionQuality: quality), jpeg.count <= maxBytes {
                    return jpeg
                }
            }
        }
        return nil
    }

    public static func loadAnimatedUIImage(for item: CustomMediaItem) -> UIImage? {
        guard let decoded = loadGIFData(for: item, maxPixelSize: 1280) else {
            let url = fileURL(for: item)
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }
        if decoded.frames.count <= 1 {
            return decoded.firstImage
        }
        let uiFrames = decoded.frames.map { UIImage(cgImage: $0) }
        return UIImage.animatedImage(with: uiFrames, duration: max(0.2, decoded.totalDuration))
    }

    private static func isGIFData(_ data: Data) -> Bool {
        guard data.count >= 6 else { return false }
        let header = String(data: data.prefix(6), encoding: .ascii) ?? ""
        return header == "GIF87a" || header == "GIF89a"
    }

    private static func gifFrameDuration(source: CGImageSource, index: Int) -> Double {
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
              let gifDict = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] else {
            return 0.1
        }
        if let unclamped = gifDict[kCGImagePropertyGIFUnclampedDelayTime] as? Double, unclamped > 0.01 {
            return unclamped
        }
        if let delay = gifDict[kCGImagePropertyGIFDelayTime] as? Double, delay > 0.01 {
            return delay
        }
        return 0.1
    }
}
