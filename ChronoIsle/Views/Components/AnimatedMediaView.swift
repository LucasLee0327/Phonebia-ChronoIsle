import QuartzCore
import SwiftUI
import UIKit

public final class LoopingMediaContainerView: UIView {
    private var currentGIFData: DecodedGIFData?
    private var isAnimatingGIF: Bool = false
    private var foregroundObserver: NSObjectProtocol?

    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        clipsToBounds = true
        layer.contentsGravity = .resizeAspectFill
        foregroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.restartAnimationIfNeeded()
            }
        }
    }

    deinit {
        if let foregroundObserver {
            NotificationCenter.default.removeObserver(foregroundObserver)
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            restartAnimationIfNeeded()
        }
    }

    public func configure(with item: CustomMediaItem, contentMode: UIView.ContentMode, maxPixelSize: Int) {
        layer.contentsGravity = (contentMode == .scaleAspectFill) ? .resizeAspectFill : .resizeAspect
        layer.removeAnimation(forKey: "chronoisle.gif.loop")

        guard let decoded = CustomMediaManager.loadGIFData(for: item, maxPixelSize: maxPixelSize),
              let firstFrame = decoded.frames.first else {
            currentGIFData = nil
            isAnimatingGIF = false
            layer.contents = nil
            return
        }

        currentGIFData = decoded
        layer.contents = firstFrame

        if decoded.frames.count > 1 {
            isAnimatingGIF = true
            applyKeyFrameAnimation(decoded)
        } else {
            isAnimatingGIF = false
        }
    }

    private func restartAnimationIfNeeded() {
        guard isAnimatingGIF, let decoded = currentGIFData, decoded.frames.count > 1 else { return }
        if layer.animation(forKey: "chronoisle.gif.loop") == nil {
            applyKeyFrameAnimation(decoded)
        }
    }

    private func applyKeyFrameAnimation(_ decoded: DecodedGIFData) {
        let total = max(0.1, decoded.totalDuration)
        var keyTimes: [NSNumber] = []
        keyTimes.reserveCapacity(decoded.frames.count + 1)

        var elapsed = 0.0
        for duration in decoded.frameDurations {
            keyTimes.append(NSNumber(value: elapsed / total))
            elapsed += duration
        }

        let animation = CAKeyframeAnimation(keyPath: "contents")
        animation.values = decoded.frames
        animation.keyTimes = keyTimes
        animation.duration = total
        animation.calculationMode = .discrete
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: "chronoisle.gif.loop")
    }
}

public struct AnimatedMediaView: UIViewRepresentable {
    public let item: CustomMediaItem
    public var contentMode: UIView.ContentMode = .scaleAspectFill
    public var maxPixelSize: Int = 1280

    public init(
        item: CustomMediaItem,
        contentMode: UIView.ContentMode = .scaleAspectFill,
        maxPixelSize: Int = 1280
    ) {
        self.item = item
        self.contentMode = contentMode
        self.maxPixelSize = maxPixelSize
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public func makeUIView(context: Context) -> LoopingMediaContainerView {
        let view = LoopingMediaContainerView()
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    public func updateUIView(_ uiView: LoopingMediaContainerView, context: Context) {
        let coord = context.coordinator
        guard coord.loadedItemID != item.id
                || coord.loadedContentMode != contentMode
                || coord.loadedMaxPixelSize != maxPixelSize else {
            return
        }
        coord.loadedItemID = item.id
        coord.loadedContentMode = contentMode
        coord.loadedMaxPixelSize = maxPixelSize
        uiView.configure(with: item, contentMode: contentMode, maxPixelSize: maxPixelSize)
    }

    public final class Coordinator {
        var loadedItemID: UUID?
        var loadedContentMode: UIView.ContentMode?
        var loadedMaxPixelSize: Int?
    }
}
