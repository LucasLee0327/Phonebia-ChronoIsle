import SwiftUI

public struct AddAppSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var searchText: String = ""
    @State private var installedPresetIDs: Set<String> = []
    @State private var customName: String = ""
    @State private var customScheme: String = ""
    @State private var strictness: StrictnessLevel = .standard

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                if !filteredAddedApps.isEmpty {
                    Section {
                        ForEach(filteredAddedApps) { app in
                            HStack(spacing: 12) {
                                Button {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    store.deleteMonitoredApp(id: app.id)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(IsleTheme.safelightRed)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: app.symbolName)
                                    .foregroundStyle(IsleTheme.color(fromHex: app.accentHex))
                                    .frame(width: 28, height: 28)
                                    .background(IsleTheme.elevatedReel)
                                    .clipShape(RoundedRectangle(cornerRadius: 7))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(app.name)
                                        .font(IsleTheme.body(15, weight: .semibold))
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                    Text(app.isEnabled ? "已加入封鎖 · \(app.strictness.displayName)" : "已加入清單（目前開關關閉）")
                                        .font(IsleTheme.body(11))
                                        .foregroundStyle(app.isEnabled ? IsleTheme.patinaGreen : IsleTheme.silverHalideSecondary)
                                }

                                Spacer()

                                Toggle("", isOn: Binding(
                                    get: { app.isEnabled },
                                    set: { _ in
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        _ = store.toggleAppEnabled(id: app.id)
                                    }
                                ))
                                .labelsHidden()
                                .tint(IsleTheme.kodakGold)
                            }
                        }
                    } header: {
                        Text("已選取的受控 App（\(store.state.monitoredApps.count)）")
                    }
                }

                if !installedUnaddedPresets.isEmpty {
                    Section {
                        ForEach(installedUnaddedPresets) { preset in
                            presetRow(preset)
                        }
                    } header: {
                        HStack(spacing: 6) {
                            Image(systemName: "iphone.gen3")
                            Text("本機偵測到已安裝的 App")
                        }
                    } footer: {
                        Text("點綠色 + 即可直接加入封鎖清單，可連續多選。")
                    }
                }

                if !otherUnaddedPresets.isEmpty {
                    Section {
                        ForEach(otherUnaddedPresets) { preset in
                            presetRow(preset)
                        }
                    } header: {
                        Text("選擇其他常見 App")
                    }
                }

                Section("找不到想要的 App？手動輸入名稱") {
                    TextField("App 名稱（例如：傳說對決 / 麥當勞）", text: $customName)
                    TextField("URL Scheme（選填，例如：garena://）", text: $customScheme)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Picker("嚴格度", selection: $strictness) {
                        ForEach(StrictnessLevel.allCases) { level in
                            Text(level.displayName).tag(level)
                        }
                    }

                    Button {
                        let trimmed = customName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        HapticAlarmEngine.shared.playSuccessPulse()
                        let app = MonitoredApp(
                            name: trimmed,
                            urlScheme: customScheme.trimmingCharacters(in: .whitespacesAndNewlines),
                            strictness: strictness
                        )
                        store.addMonitoredApp(app)
                        customName = ""
                        customScheme = ""
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(IsleTheme.patinaGreen)
                            Text("加入自訂 App")
                        }
                    }
                    .disabled(customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .searchable(text: $searchText, prompt: "搜尋 App 名稱或分類")
            .ruleGuardAlert()
            .navigationTitle("選擇受控 App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .font(IsleTheme.body(14, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
            }
            .task {
                installedPresetIDs = InstalledAppScanner.scanInstalledPresetIDs()
            }
        }
    }

    private func presetRow(_ preset: MonitoredAppPreset) -> some View {
        Button {
            HapticAlarmEngine.shared.playSuccessPulse()
            store.addMonitoredApp(preset.toMonitoredApp(strictness: strictness))
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(IsleTheme.patinaGreen)

                Image(systemName: preset.symbolName)
                    .foregroundStyle(IsleTheme.color(fromHex: preset.accentHex))
                    .frame(width: 28, height: 28)
                    .background(IsleTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(IsleTheme.body(15, weight: .semibold))
                        .foregroundStyle(IsleTheme.ivoryInk)
                    Text(preset.category)
                        .font(IsleTheme.body(11))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }

                Spacer()
            }
        }
    }

    private var normalizedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var filteredAddedApps: [MonitoredApp] {
        guard !normalizedQuery.isEmpty else { return store.state.monitoredApps }
        return store.state.monitoredApps.filter {
            $0.name.lowercased().contains(normalizedQuery)
        }
    }

    private var unaddedPresets: [MonitoredAppPreset] {
        MonitoredAppPreset.catalog.filter { preset in
            let alreadyAdded = store.state.monitoredApps.contains {
                MonitoredAppPreset.fuzzyMatchName(preset.name, against: $0)
            }
            guard !alreadyAdded else { return false }
            guard !normalizedQuery.isEmpty else { return true }
            return preset.name.lowercased().contains(normalizedQuery)
                || preset.category.lowercased().contains(normalizedQuery)
                || preset.aliases.contains { $0.lowercased().contains(normalizedQuery) }
        }
    }

    private var installedUnaddedPresets: [MonitoredAppPreset] {
        unaddedPresets.filter { installedPresetIDs.contains($0.id) }
    }

    private var otherUnaddedPresets: [MonitoredAppPreset] {
        unaddedPresets.filter { !installedPresetIDs.contains($0.id) }
    }
}
