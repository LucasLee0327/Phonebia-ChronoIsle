import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

public struct QRKeyGeneratorView: View {
    @State private var store = PhonebiaStore.shared
    private let context = CIContext()

    public init() {}

    public var body: some View {
        let config = store.state.qrKeyConfig
        let qrImage = makeQRCodeUIImage(from: config.qrPayload)

        return CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader("QR KEY", title: "L4 實體 QR Code 鑰匙", trailing: config.isEnabled ? "ACTIVE" : "OPT-IN")

                Text("列印並張貼於書桌外或客廳牆面。啟用 L4 實體鑰匙後，須起身掃碼才能瞬間解除 L4 鎖定（仍保留 180 秒冷靜滑條容錯）。")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.silverHalideSecondary)

                Toggle("啟用實體 QR Code 鑰匙", isOn: Binding(
                    get: { store.state.qrKeyConfig.isEnabled },
                    set: { val in
                        var updated = store.state.qrKeyConfig
                        updated.isEnabled = val
                        store.updateQRKeyConfig(updated)
                    }
                ))
                .font(.subheadline)
                .tint(IsleTheme.kodakGold)

                if let qrImage {
                    HStack {
                        Spacer()
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 156, height: 156)
                            .padding(10)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        Spacer()
                    }
                    .padding(.vertical, 4)

                    HStack(spacing: 10) {
                        ShareLink(
                            item: Image(uiImage: qrImage),
                            preview: SharePreview("Chrono Isle 實體 QR Code 鑰匙", image: Image(uiImage: qrImage))
                        ) {
                            Label("匯出／列印 QR 圖", systemImage: "square.and.arrow.up")
                                .font(IsleTheme.mono(11, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(IsleTheme.kodakGold)
                                .foregroundStyle(IsleTheme.cinemaObsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                        }

                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.regenerateQRKeyToken()
                        } label: {
                            Label("換新鑰匙", systemImage: "arrow.clockwise")
                                .font(IsleTheme.mono(11, weight: .bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(IsleTheme.elevatedReel)
                                .foregroundStyle(IsleTheme.ivoryInk)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func makeQRCodeUIImage(from string: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
