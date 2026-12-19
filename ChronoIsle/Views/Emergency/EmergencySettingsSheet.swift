import SwiftUI

public struct EmergencySettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var config: EmergencyConfig

    public init() {
        _config = State(initialValue: PhonebiaStore.shared.state.emergencyConfig)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("⚡ 極速短時通行（急用秒開）") {
                    Toggle("啟用免等待極速短時通行", isOn: $config.instantPassEnabled)
                    if config.instantPassEnabled {
                        Picker("超短通行時長", selection: $config.instantPassDurationMinutes) {
                            Text("1 分鐘").tag(1)
                            Text("2 分鐘（建議）").tag(2)
                            Text("3 分鐘").tag(3)
                        }
                    }
                    Text("點擊後免等待立刻放行並開啟目標 App；靠極短時效防止滑手機，到期立即恢復封鎖。")
                        .font(.caption)
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }

                Section("一般長時通行・冷靜等待時間（全程無聲）") {
                    Picker("基礎冷靜秒數", selection: $config.cooldownSeconds) {
                        Text("5 秒").tag(5)
                        Text("10 秒").tag(10)
                        Text("15 秒").tag(15)
                        Text("25 秒（建議）").tag(25)
                        Text("45 秒").tag(45)
                        Text("60 秒").tag(60)
                    }
                }

                Section("驗證阻力選項") {
                    Picker("摩擦模式", selection: $config.frictionMode) {
                        ForEach(EmergencyFrictionMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    Text(config.frictionMode.summary)
                        .font(.caption)
                        .foregroundStyle(IsleTheme.silverHalideSecondary)

                    if config.frictionMode.requiresHold {
                        Stepper("長按確認秒數：\(config.holdDurationSeconds) 秒", value: $config.holdDurationSeconds, in: 3...20)
                    }

                    if config.frictionMode.requiresPhrase {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("自訂承諾句")
                                .font(.caption)
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                            TextField("承諾句", text: $config.commitmentPhrase)
                        }
                    }
                }

                Section("⏰ 嚴格到期執行（時間到絕不放水）") {
                    Toggle("時間一到於背景強制拉響警報", isOn: $config.strictPassExpiryAlarm)
                    Toggle("離開 App 時自動收回剩餘通行時間", isOn: $config.autoRevokePassOnAppClose)
                    HStack(spacing: 6) {
                        Image(systemName: store.hasVerifiedAppCloseAutomation ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(store.hasVerifiedAppCloseAutomation ? IsleTheme.patinaGreen : IsleTheme.kodakGold)
                        Text(store.hasVerifiedAppCloseAutomation
                             ? "已偵測「App 已關閉」自動化訊號，離開時可精準撤防"
                             : "尚未偵測「App 已關閉」自動化，到期將靜默恢復封鎖以防誤響")
                            .font(.caption)
                            .foregroundStyle(store.hasVerifiedAppCloseAutomation ? IsleTheme.patinaGreen : IsleTheme.kodakGold)
                    }
                    Text("開啟背景警報守衛後，只有在實際開啟受控 App 且尚未離開時，通行時間一到才會在背景拉響警報；需先在捷徑建立「App 已關閉 → 通知 Chrono Isle 已離開受控 App」自動化才會啟用，以避免未使用受控 App 時誤響。")
                        .font(.caption)
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }

                Section("誠實配額與懲罰") {
                    Toggle("啟用每日免費額度限制", isOn: $config.dailyQuotaEnabled)
                    if config.dailyQuotaEnabled {
                        Stepper("每日免費次數：\(config.dailyFreeQuota) 次", value: $config.dailyFreeQuota, in: 1...5)
                        Toggle("超額時自動倍增冷靜時間", isOn: $config.escalateCooldownWhenOverQuota)
                    }
                }
            }
            .navigationTitle("緊急通道防作弊設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        store.updateEmergencyConfig(config)
                        dismiss()
                    }
                }
            }
        }
    }
}
