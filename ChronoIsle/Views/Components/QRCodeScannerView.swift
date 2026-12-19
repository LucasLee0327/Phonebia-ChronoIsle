import AVFoundation
import SwiftUI
import UIKit

public struct QRCodeScannerView: View {
    @Environment(\.dismiss) private var dismiss
    public let expectedPayload: String
    public let onMatched: () -> Void

    @State private var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var errorHint: String?

    public init(expectedPayload: String, onMatched: @escaping () -> Void) {
        self.expectedPayload = expectedPayload
        self.onMatched = onMatched
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                IsleTheme.cinemaObsidian.ignoresSafeArea()

                if AVCaptureDevice.default(for: .video) == nil {
                    fallbackStateView(
                        icon: "camera.metering.unknown",
                        title: "此裝置無可用相機（或目前為模擬器）",
                        subtitle: "請改用下方的 180 秒冷靜容錯滑條解除 L4 鎖定。"
                    )
                } else if authorizationStatus == .denied || authorizationStatus == .restricted {
                    fallbackStateView(
                        icon: "camera.fill.badge.ellipsis",
                        title: "尚未取得相機權限",
                        subtitle: "請至「設定 → Chrono Isle → 相機」開啟權限以掃描實體 QR Code 鑰匙。"
                    )
                } else {
                    ZStack {
                        QRCameraPreviewRepresentable { code in
                            if code.trimmingCharacters(in: .whitespacesAndNewlines) == expectedPayload {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                onMatched()
                                dismiss()
                            } else {
                                HapticAlarmEngine.shared.playWarningBump()
                                errorHint = "掃描到不符的 QR Code，請對準本機專屬鑰匙。"
                            }
                        }
                        .ignoresSafeArea()

                        VStack {
                            Spacer()
                            RoundedRectangle(cornerRadius: 18)
                                .strokeBorder(IsleTheme.kodakGold, lineWidth: 2.5)
                                .frame(width: 220, height: 220)
                            Spacer()
                            if let errorHint {
                                Text(errorHint)
                                    .font(IsleTheme.mono(12, weight: .bold))
                                    .foregroundStyle(IsleTheme.hazardAmber)
                                    .padding(10)
                                    .background(Color.black.opacity(0.75))
                                    .clipShape(Capsule())
                                    .padding(.bottom, 24)
                            } else {
                                Text("將實體 QR Code 鑰匙置於框線中央")
                                    .font(IsleTheme.mono(12, weight: .semibold))
                                    .foregroundStyle(IsleTheme.ivoryInk)
                                    .padding(10)
                                    .background(Color.black.opacity(0.7))
                                    .clipShape(Capsule())
                                    .padding(.bottom, 24)
                            }
                        }
                    }
                }
            }
            .navigationTitle("掃描實體 QR 鑰匙")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .task {
                if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    authorizationStatus = granted ? .authorized : .denied
                }
            }
        }
    }

    private func fallbackStateView(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 44))
                .foregroundStyle(IsleTheme.kodakGold)
            Text(title)
                .font(IsleTheme.serif(18, weight: .bold))
                .foregroundStyle(IsleTheme.ivoryInk)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}

private struct QRCameraPreviewRepresentable: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCodeScanned: onCodeScanned)
    }

    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        let onCodeScanned: (String) -> Void
        private var lastScanTime: Date = .distantPast

        init(onCodeScanned: @escaping (String) -> Void) {
            self.onCodeScanned = onCodeScanned
        }

        func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            let now = Date()
            guard now.timeIntervalSince(lastScanTime) >= 1.0 else { return }
            guard let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  readable.type == .qr,
                  let value = readable.stringValue else {
                return
            }
            lastScanTime = now
            DispatchQueue.main.async {
                self.onCodeScanned(value)
            }
        }
    }

    final class ScannerViewController: UIViewController {
        weak var delegate: Coordinator?
        private var captureSession: AVCaptureSession?
        private var previewLayer: AVCaptureVideoPreviewLayer?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black

            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device) else {
                return
            }

            let session = AVCaptureSession()
            if session.canAddInput(input) {
                session.addInput(input)
            }
            let output = AVCaptureMetadataOutput()
            if session.canAddOutput(output) {
                session.addOutput(output)
                output.setMetadataObjectsDelegate(delegate, queue: .main)
                output.metadataObjectTypes = [.qr]
            }

            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.addSublayer(layer)

            captureSession = session
            previewLayer = layer

            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.bounds
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if let session = captureSession, session.isRunning {
                DispatchQueue.global(qos: .userInitiated).async {
                    session.stopRunning()
                }
            }
        }
    }
}
