import SwiftUI

public struct SettingsLockedOverlayView: View {
    public let sectionTitle: String

    @State private var store = PhonebiaStore.shared
    @State private var enteredPIN: String = ""
    @State private var wrongAttempt: Bool = false

    public init(sectionTitle: String) {
        self.sectionTitle = sectionTitle
    }

    public var body: some View {
        ZStack {
            IsleTheme.cinemaObsidian.ignoresSafeArea()

            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(IsleTheme.kodakGold.opacity(0.14))
                            .frame(width: 72, height: 72)
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(IsleTheme.kodakGold)
                    }

                    Text("SETTINGS LOCKED · \(sectionTitle)")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.kodakGold)
                        .tracking(1.3)

                    Text("輸入設定保護密碼以編輯")
                        .font(IsleTheme.editorialSerif(20, weight: .bold))
                        .foregroundStyle(IsleTheme.ivoryInk)

                    Text("此密碼可防止衝動時自行調低音量、關閉規則或撤換提醒音效。")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { idx in
                        Circle()
                            .fill(idx < enteredPIN.count
                                  ? (wrongAttempt ? IsleTheme.safelightRed : IsleTheme.kodakGold)
                                  : IsleTheme.elevatedReel)
                            .frame(width: 16, height: 16)
                            .overlay(
                                Circle()
                                    .strokeBorder(IsleTheme.hairline, lineWidth: 0.8)
                            )
                    }
                    if enteredPIN.count > 4 {
                        ForEach(4..<enteredPIN.count, id: \.self) { _ in
                            Circle()
                                .fill(wrongAttempt ? IsleTheme.safelightRed : IsleTheme.kodakGold)
                                .frame(width: 16, height: 16)
                        }
                    }
                }
                .padding(.vertical, 6)

                if wrongAttempt {
                    Text("密碼錯誤，請再試一次")
                        .font(IsleTheme.body(12, weight: .semibold))
                        .foregroundStyle(IsleTheme.safelightRed)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.fixed(76), spacing: 14), count: 3), spacing: 14) {
                    ForEach(1...9, id: \.self) { digit in
                        keypadButton(label: "\(digit)") {
                            appendDigit("\(digit)")
                        }
                    }

                    keypadButton(label: "清除", isUtility: true) {
                        enteredPIN = ""
                        wrongAttempt = false
                    }

                    keypadButton(label: "0") {
                        appendDigit("0")
                    }

                    keypadButton(systemImage: "delete.left.fill", isUtility: true) {
                        if !enteredPIN.isEmpty {
                            enteredPIN.removeLast()
                            wrongAttempt = false
                        }
                    }
                }

                Button("解鎖設定") {
                    attemptUnlock()
                }
                .buttonStyle(CinemaActionButtonStyle())
                .frame(width: 240)
                .disabled(enteredPIN.count < 4)
            }
            .padding(24)
        }
    }

    private func keypadButton(
        label: String? = nil,
        systemImage: String? = nil,
        isUtility: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            HapticAlarmEngine.shared.playHardwareClick()
            action()
        } label: {
            ZStack {
                Circle()
                    .fill(isUtility ? IsleTheme.elevatedReel : IsleTheme.celluloidSurface)
                    .frame(width: 68, height: 68)
                    .overlay(Circle().strokeBorder(IsleTheme.hairline, lineWidth: 0.8))
                if let label {
                    Text(label)
                        .font(isUtility ? IsleTheme.body(13, weight: .semibold) : IsleTheme.numeric(24, weight: .semibold))
                        .foregroundStyle(isUtility ? IsleTheme.silverHalideSecondary : IsleTheme.ivoryInk)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func appendDigit(_ d: String) {
        guard enteredPIN.count < 6 else { return }
        wrongAttempt = false
        enteredPIN.append(d)
        if enteredPIN.count >= 4 {
            if store.unlockSettings(with: enteredPIN) {
                HapticAlarmEngine.shared.playSuccessPulse()
                enteredPIN = ""
            } else if enteredPIN.count == 6 {
                triggerWrongFeedback()
            }
        }
    }

    private func attemptUnlock() {
        if store.unlockSettings(with: enteredPIN) {
            HapticAlarmEngine.shared.playSuccessPulse()
            enteredPIN = ""
            wrongAttempt = false
        } else {
            triggerWrongFeedback()
        }
    }

    private func triggerWrongFeedback() {
        HapticAlarmEngine.shared.playWarningBump()
        wrongAttempt = true
        enteredPIN = ""
    }
}

public struct PasscodeSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var firstPIN: String = ""
    @State private var confirmPIN: String = ""
    @State private var currentPINToDisable: String = ""
    @State private var errorMessage: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            Form {
                if store.state.settingsLockEnabled {
                    Section("目前已啟用設定保護密碼") {
                        Text("當你切離 App 或手動點右上角鎖頭後，必須輸入密碼才能修改規則、音效或圖片。")
                            .font(.caption)
                            .foregroundStyle(IsleTheme.silverHalideSecondary)

                        Button("立即重新鎖定設定頁面") {
                            store.relockSettings()
                            dismiss()
                        }
                        .foregroundStyle(IsleTheme.kodakGold)
                    }

                    Section("解除密碼鎖定") {
                        SecureField("輸入目前密碼以關閉保護", text: $currentPINToDisable)
                            .keyboardType(.numberPad)
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(IsleTheme.safelightRed)
                        }
                        Button("確認移除設定密碼", role: .destructive) {
                            if store.disableSettingsPasscode(with: currentPINToDisable) {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                dismiss()
                            } else {
                                HapticAlarmEngine.shared.playWarningBump()
                                errorMessage = "密碼不正確，無法移除保護。"
                            }
                        }
                        .disabled(currentPINToDisable.count < 4)
                    }
                } else {
                    Section("設定 4～6 位數字密碼") {
                        SecureField("輸入密碼（4～6 位數字）", text: $firstPIN)
                            .keyboardType(.numberPad)
                        SecureField("再次確認密碼", text: $confirmPIN)
                            .keyboardType(.numberPad)

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(IsleTheme.safelightRed)
                        }
                    }

                    Section("注意事項") {
                        Text("請務必記住密碼，或交由可信任的朋友保管。為了防範自己繞開戒除機制，App 內沒有忘記密碼的後門（忘記只能重裝 App）。")
                            .font(.caption)
                            .foregroundStyle(IsleTheme.silverHalideSecondary)

                        Button("啟用設定密碼鎖") {
                            let p1 = firstPIN.trimmingCharacters(in: .whitespacesAndNewlines)
                            let p2 = confirmPIN.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard p1.count >= 4, p1.count <= 6, p1.allSatisfy(\.isNumber) else {
                                errorMessage = "密碼需為 4 至 6 位純數字。"
                                return
                            }
                            guard p1 == p2 else {
                                errorMessage = "兩次輸入的密碼不一致。"
                                return
                            }
                            store.enableSettingsPasscode(p1)
                            HapticAlarmEngine.shared.playSuccessPulse()
                            dismiss()
                        }
                        .foregroundStyle(IsleTheme.kodakGold)
                    }
                }
            }
            .navigationTitle("設定密碼保護")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
}
