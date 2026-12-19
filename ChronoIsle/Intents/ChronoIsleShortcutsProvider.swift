import AppIntents

public struct ChronoIsleShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CheckAppAccessIntent(),
            phrases: [
                "檢查 \(.applicationName) 是否封鎖",
                "用 \(.applicationName) 檢查 App 規則"
            ],
            shortTitle: "檢查攔截規則",
            systemImageName: "shield.lefthalf.filled"
        )
        AppShortcut(
            intent: TriggerAlarmIntent(),
            phrases: [
                "啟動 \(.applicationName) 警報",
                "用 \(.applicationName) 拉響警報"
            ],
            shortTitle: "啟動警報畫面",
            systemImageName: "exclamationmark.triangle.fill"
        )
        AppShortcut(
            intent: OpenEmergencyPassIntent(),
            phrases: [
                "開啟 \(.applicationName) 緊急通行",
                "向 \(.applicationName) 申請無聲通行證"
            ],
            shortTitle: "無聲緊急通行",
            systemImageName: "key.radiowaves.forward"
        )
        AppShortcut(
            intent: InstantShortPassIntent(),
            phrases: [
                "使用 \(.applicationName) 極速短時通行",
                "用 \(.applicationName) 秒開急用通行證"
            ],
            shortTitle: "極速短時通行",
            systemImageName: "bolt.fill"
        )
        AppShortcut(
            intent: QuickLockIntent(),
            phrases: [
                "開啟 \(.applicationName) 專注鎖定",
                "立刻鎖定 \(.applicationName)"
            ],
            shortTitle: "即時專注鎖定",
            systemImageName: "lock.fill"
        )
    }
}
