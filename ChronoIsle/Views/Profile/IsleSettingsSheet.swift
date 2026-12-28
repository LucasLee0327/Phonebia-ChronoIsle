import SwiftUI
import UniformTypeIdentifiers

private struct ChronoIsleBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    let data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

public struct IsleSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showPasscodeSetup = false
    @State private var showClearConfirm = false
    @State private var showClearIslandConfirm = false
    @State private var birthYearSelection: Int = 2002
    @State private var backupDocument: ChronoIsleBackupDocument?
    @State private var showBackupExporter = false
    @State private var showBackupImporter = false
    @State private var backupAlertTitle = ""
    @State private var backupAlertMessage = ""
    @State private var showBackupAlert = false

    public init() {}

    public var body: some View {
        let info = store.signatureExpirationInfo()
        let daysLeft = ProvisioningProfileReader.daysRemaining(until: info.expirationDate)

        NavigationStack {
            Form {
                Section("免費側載簽章狀態（Sideloadly / SideStore）") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("剩餘 \(daysLeft) 天（\(info.expirationDate.formatted(date: .abbreviated, time: .shortened))）")
                                    .font(IsleTheme.display(15, weight: .bold))
                                    .foregroundStyle(daysLeft <= 2 ? IsleTheme.breakingRed : IsleTheme.dawnAmber)
                                Text(info.isFromEmbeddedProfile ? "已自動解析內嵌簽章描述檔" : "模擬器或無描述檔（採 7 天預設估算）")
                                    .font(.caption)
                                    .foregroundStyle(IsleTheme.mistSecondary)
                            }
                            Spacer()
                            if !info.isFromEmbeddedProfile {
                                Button("我剛續簽") {
                                    HapticAlarmEngine.shared.playSuccessPulse()
                                    store.markResignedNow()
                                    NotificationService.shared.scheduleSideStoreResignReminder(
                                        expirationDate: store.signatureExpirationInfo().expirationDate
                                    )
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        Text("每 5～6 天把手機插上 Windows 電腦 USB 15 秒，Sideloadly 就會自動續簽（不需要 Wi-Fi）。萬一不慎過期打不開，請直接重簽覆蓋，絕對不要刪除 App，否則島嶼資料會消失。")
                            .font(.caption)
                            .foregroundStyle(IsleTheme.mistSecondary)
                            .lineSpacing(2)
                    }
                }

                Section("空島顯示與提醒") {
                    Picker("預設島嶼渲染引擎", selection: Binding(
                        get: { store.state.isleWorld.rendererStyle },
                        set: { store.setRendererStyle($0) }
                    )) {
                        ForEach(IsleRendererStyle.allCases) { s in
                            Text(s.fullTitle).tag(s)
                        }
                    }

                    Toggle("晚間 21:30 提醒待拆禮盒／待修廢墟", isOn: Binding(
                        get: { store.state.alarmSettings.nightlyIslandReminderEnabled },
                        set: { val in
                            var s = store.state.alarmSettings
                            s.nightlyIslandReminderEnabled = val
                            store.updateAlarmSettings(s)
                            if !val { NotificationService.shared.cancelNightlyIslandReminder() }
                        }
                    ))
                    .tint(IsleTheme.dawnAmber)
                }

                Section("人生 4000 週年鑑設定") {
                    Picker("出生年份", selection: $birthYearSelection) {
                        ForEach(1955...2018, id: \.self) { year in
                            Text("\(String(year)) 年").tag(year)
                        }
                    }
                    Button("儲存出生年份") {
                        store.updateUserBirthYear(birthYearSelection)
                        HapticAlarmEngine.shared.playSuccessPulse()
                    }
                }

                Section("系統整合與演練") {
                    Button {
                        dismiss()
                        router.presentOnboardingWizard = true
                    } label: {
                        Label("iOS 捷徑自動化設定與狀態檢查", systemImage: "bolt.shield")
                    }

                    Button {
                        dismiss()
                        AlarmCoordinator.shared.triggerTestIsleBreach(level: 3)
                    } label: {
                        Label("立即演練 L3 巨型大拇指怪獸登陸", systemImage: "exclamationmark.triangle.fill")
                    }

                    Button {
                        showPasscodeSetup = true
                    } label: {
                        Label(
                            store.state.settingsLockEnabled ? "管理設定保護密碼（已啟用）" : "設定防手滑保護密碼（PIN）",
                            systemImage: store.state.settingsLockEnabled ? "lock.fill" : "lock.open"
                        )
                    }
                }

                Section("島嶼資料備份與還原") {
                    Button {
                        do {
                            let data = try store.exportBackupData()
                            backupDocument = ChronoIsleBackupDocument(data: data)
                            showBackupExporter = true
                        } catch {
                            backupAlertTitle = "匯出失敗"
                            backupAlertMessage = error.localizedDescription
                            showBackupAlert = true
                        }
                    } label: {
                        Label("匯出島嶼備份檔（存到 iCloud / 檔案）", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showBackupImporter = true
                    } label: {
                        Label("從備份檔還原島嶼資料", systemImage: "square.and.arrow.down")
                    }

                    Text("建議每月存一份備份檔到「iCloud 雲碟」，就算誤刪 App 或換手機，也能把所有建築與專注紀錄救回來。封鎖中不能還原，今天已用的次數與額度也會保留。")
                        .font(.caption)
                        .foregroundStyle(IsleTheme.mistSecondary)
                }

                Section("示範與資料管理") {
                    Button("載入 10 棟示範奇蹟城市（只在空島時可用）") {
                        store.loadShowcaseIsland()
                        HapticAlarmEngine.shared.playSuccessPulse()
                    }
                    .disabled(!store.state.isleWorld.buildings.isEmpty)
                    Button("清空島上建築（重新開始空島）", role: .destructive) {
                        showClearIslandConfirm = true
                    }
                    .alert("確定清空整座島？", isPresented: $showClearIslandConfirm) {
                        Button("取消", role: .cancel) {}
                        Button("清空", role: .destructive) { store.clearIslandBuildings() }
                    } message: {
                        Text("島上與倉庫的 \(store.state.isleWorld.buildings.count) 棟建築和未拆禮盒都會消失，無法復原。圖鑑解鎖紀錄會保留。")
                    }
                    Button("清除所有歷史紀錄與帳本", role: .destructive) {
                        showClearConfirm = true
                    }
                }
            }
            .navigationTitle("島嶼設定與系統資訊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
            .fileExporter(
                isPresented: $showBackupExporter,
                document: backupDocument,
                contentType: .json,
                defaultFilename: Self.backupFilename()
            ) { result in
                switch result {
                case .success:
                    HapticAlarmEngine.shared.playSuccessPulse()
                    backupAlertTitle = "備份已儲存"
                    backupAlertMessage = "你的空島與專注紀錄已成功匯出。記得留在「檔案」App 或 iCloud 雲碟中備用。"
                    showBackupAlert = true
                case .failure(let error):
                    let nsError = error as NSError
                    guard nsError.code != NSUserCancelledError else { return }
                    backupAlertTitle = "匯出失敗"
                    backupAlertMessage = error.localizedDescription
                    showBackupAlert = true
                }
            }
            .fileImporter(
                isPresented: $showBackupImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleBackupImport(result)
            }
            .alert(backupAlertTitle, isPresented: $showBackupAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text(backupAlertMessage)
            }
            .alert("確定清除所有歷史紀錄？", isPresented: $showClearConfirm) {
                Button("取消", role: .cancel) {}
                Button("清除", role: .destructive) {
                    store.clearAnalyticsHistory()
                }
            }
            .onAppear {
                birthYearSelection = store.state.mayorProfile.userBirthYear ?? 2002
            }
        }
    }

    private func handleBackupImport(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            let data = try Data(contentsOf: url)
            try store.importBackupData(data)
            HapticAlarmEngine.shared.playSuccessPulse()
            backupAlertTitle = "還原成功"
            backupAlertMessage = "已成功載入備份檔，共還原 \(store.state.isleWorld.buildings.count) 棟建築與所有紀錄。"
            showBackupAlert = true
        } catch {
            let nsError = error as NSError
            guard nsError.code != NSUserCancelledError else { return }
            backupAlertTitle = "還原失敗"
            backupAlertMessage = error.localizedDescription
            showBackupAlert = true
        }
    }

    private static func backupFilename(now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "ChronoIsle-backup-\(formatter.string(from: now)).json"
    }
}
