import SwiftUI

public struct AddWebsiteSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var searchText: String = ""
    @State private var customDomain: String = ""
    @State private var customName: String = ""
    @State private var alwaysBlock: Bool = false

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                if !filteredAddedWebsites.isEmpty {
                    Section {
                        ForEach(filteredAddedWebsites) { site in
                            HStack(spacing: 12) {
                                Button {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    store.deleteBlockedWebsite(id: site.id)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(IsleTheme.safelightRed)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "globe")
                                    .foregroundStyle(IsleTheme.kodakGold)
                                    .frame(width: 28, height: 28)
                                    .background(IsleTheme.elevatedReel)
                                    .clipShape(RoundedRectangle(cornerRadius: 7))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(site.displayName)
                                        .font(IsleTheme.body(15, weight: .semibold))
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                    Text("\(site.domain) · \(site.alwaysBlock ? "24H 全天候封鎖" : "跟隨禁用排程")")
                                        .font(IsleTheme.body(11))
                                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                                }

                                Spacer()

                                Toggle("", isOn: Binding(
                                    get: { site.isEnabled },
                                    set: { _ in
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        store.toggleWebsiteEnabled(id: site.id)
                                    }
                                ))
                                .labelsHidden()
                                .tint(IsleTheme.kodakGold)
                            }
                        }
                    } header: {
                        Text("已加入封鎖的網站（\(store.state.blockedWebsites.count)）")
                    }
                }

                Section("手動輸入特定網站網域") {
                    TextField("網域或網址（例如：threads.net / x.com）", text: $customDomain)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    TextField("顯示名稱（選填，預設為網域）", text: $customName)
                    Toggle("24 小時全天候封鎖（不限排程時段）", isOn: $alwaysBlock)
                        .tint(IsleTheme.kodakGold)

                    Button {
                        let normalized = BlockedWebsite.normalizeDomain(customDomain)
                        guard !normalized.isEmpty else { return }
                        HapticAlarmEngine.shared.playSuccessPulse()
                        let site = BlockedWebsite(
                            domain: normalized,
                            displayName: customName.isEmpty ? normalized : customName,
                            category: "自訂網站",
                            isEnabled: true,
                            alwaysBlock: alwaysBlock
                        )
                        store.addBlockedWebsite(site)
                        customDomain = ""
                        customName = ""
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(IsleTheme.patinaGreen)
                            Text("加入網站封鎖清單")
                        }
                    }
                    .disabled(!isValidDomain)
                }

                if !unaddedPresets.isEmpty {
                    Section {
                        ForEach(unaddedPresets) { preset in
                            Button {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                store.addBlockedWebsite(preset.toBlockedWebsite(alwaysBlock: alwaysBlock))
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(IsleTheme.patinaGreen)

                                    Image(systemName: "safari.fill")
                                        .foregroundStyle(IsleTheme.patinaGreen)
                                        .frame(width: 28, height: 28)
                                        .background(IsleTheme.elevatedReel)
                                        .clipShape(RoundedRectangle(cornerRadius: 7))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(preset.displayName)
                                            .font(IsleTheme.body(15, weight: .semibold))
                                            .foregroundStyle(IsleTheme.ivoryInk)
                                        Text("\(preset.category) · \(preset.domain)")
                                            .font(IsleTheme.body(11))
                                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                                    }
                                    Spacer()
                                }
                            }
                        }
                    } header: {
                        Text("一鍵加入常見成癮網站")
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜尋網站或網域")
            .navigationTitle("選擇封鎖網站")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .font(IsleTheme.body(14, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
            }
        }
    }

    /// 只打「threads」不會比對到任何網站，所以至少要有一個點。
    private var isValidDomain: Bool {
        let domain = BlockedWebsite.normalizeDomain(customDomain)
        return domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".") && !domain.contains(" ")
    }

    private var normalizedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var filteredAddedWebsites: [BlockedWebsite] {
        guard !normalizedQuery.isEmpty else { return store.state.blockedWebsites }
        return store.state.blockedWebsites.filter {
            $0.displayName.lowercased().contains(normalizedQuery)
                || $0.domain.lowercased().contains(normalizedQuery)
        }
    }

    private var unaddedPresets: [BlockedWebsitePreset] {
        BlockedWebsitePreset.catalog.filter { preset in
            let alreadyAdded = store.state.blockedWebsites.contains {
                BlockedWebsite.normalizeDomain($0.domain) == BlockedWebsite.normalizeDomain(preset.domain)
            }
            guard !alreadyAdded else { return false }
            guard !normalizedQuery.isEmpty else { return true }
            return preset.displayName.lowercased().contains(normalizedQuery)
                || preset.domain.lowercased().contains(normalizedQuery)
                || preset.category.lowercased().contains(normalizedQuery)
        }
    }
}
