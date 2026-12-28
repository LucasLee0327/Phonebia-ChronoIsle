import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

public struct AlarmStudioView: View {
    private enum HeadphonePolicy: String, CaseIterable, Identifiable {
        case silentHaptic = "純強震動"
        case safeCap = "55% 上限"
        case fullVolume = "照常播放"

        var id: String { rawValue }
    }

    @State private var store = PhonebiaStore.shared
    @State private var audio = AlarmAudioEngine.shared
    @State private var coordinator = AlarmCoordinator.shared

    @State private var showVoiceRecorder: Bool = false
    @State private var showAudioImporter: Bool = false
    @State private var showMediaImporter: Bool = false
    @State private var pickedPhotoItems: [PhotosPickerItem] = []
    @State private var audioErrorMessage: String?

    @State private var showExtremeWarning: Bool = false
    @State private var pendingExtremeSound: AlarmSoundProfile?
    @State private var showExtremeSection: Bool = false

    @State private var showPasscodeSetup: Bool = false
    @State private var newCustomQuote: String = ""
    @State private var mediaErrorMessage: String?
    @State private var selectedTestLevel: Int = 2

    public let isEmbedded: Bool

    public init(isEmbedded: Bool = false) {
        self.isEmbedded = isEmbedded
    }

    public var body: some View {
        if isEmbedded {
            studioBodyContent
        } else {
            NavigationStack {
                Group {
                    if store.requiresPasscodeForSettings {
                        SettingsLockedOverlayView(sectionTitle: "DIRECTOR MEDIA")
                    } else {
                        ScrollView {
                            studioBodyContent
                                .padding(.horizontal, 20)
                                .padding(.vertical, 16)
                        }
                        .cinemaScrollEdgeSafe()
                    }
                }
                .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
                .navigationTitle("警報聲畫庫")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            showPasscodeSetup = true
                        } label: {
                            Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                                .symbolRenderingMode(.monochrome)
                                .foregroundStyle(store.state.settingsLockEnabled ? IsleTheme.kodakGold : IsleTheme.ivoryInk.opacity(0.85))
                        }
                        .accessibilityLabel("設定密碼保護")
                    }
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
            }
        }
    }

    private var settings: AlarmSettings {
        store.state.alarmSettings
    }

    private var studioBodyContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            escalationAudioMappingStrip
            EditorialRule()
            customAudioSection
            EditorialRule()
            customBackdropSection
            EditorialRule()
            builtInAudioSection
            EditorialRule()
            quoteBankSection
            EditorialRule()
            audioPhysicsSection
            EditorialRule()
            liveRehearsalSection
        }
        .sheet(isPresented: $showVoiceRecorder) {
            VoiceRecorderSheet()
        }
        .sheet(isPresented: $showExtremeWarning) {
            ExtremeModeWarningSheet {
                updateSettings { $0.extremeRedWashEnabled = true }
                if let sound = pendingExtremeSound {
                    updateSettings { $0.soundProfile = sound }
                }
                pendingExtremeSound = nil
                showExtremeSection = true
            }
        }
        .onChange(of: pickedPhotoItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                await handlePickedPhotoItems(items)
            }
        }
        .onDisappear {
            if audio.isPreviewing {
                audio.stop(restoreVolume: false)
            }
        }
    }

    // MARK: - 0. L0-L4 Role Banner

    private var escalationAudioMappingStrip: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "film.stack")
                .font(.subheadline)
                .foregroundStyle(IsleTheme.kodakGold)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("L0–L1 僅輕拍震動，L2 以上倒數歸零後才會引爆音效與背景")
                    .font(IsleTheme.body(13, weight: .semibold))
                    .foregroundStyle(IsleTheme.ivoryInk)
                Text("自錄黑歷史吐槽 ＋ 隨機梗圖輪播，是最能打破大拇指麻木的組合。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(IsleTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(IsleTheme.hairline, lineWidth: 0.6)
        )
    }

    // MARK: - 1. Custom Audio / Voice Recorder / Shuffle (Primary Weapon)

    private var customAudioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "CUSTOM AUDIO",
                title: "自錄吐槽／迷因音檔庫",
                trailing: settings.soundProfile == .customAudio ? "啟用中" : "未選用"
            )

            HStack(spacing: 10) {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showVoiceRecorder = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "mic.fill")
                        Text("錄製吐槽語音")
                            .font(IsleTheme.body(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(IsleTheme.kodakGold.opacity(0.16))
                    .foregroundStyle(IsleTheme.kodakGold)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(IsleTheme.kodakGold.opacity(0.38), lineWidth: 0.7)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    showAudioImporter = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.down")
                        Text("匯入音效／音樂")
                            .font(IsleTheme.body(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(IsleTheme.celluloidSurface)
                    .foregroundStyle(IsleTheme.ivoryInk)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(IsleTheme.hairline, lineWidth: 0.7)
                    )
                }
                .buttonStyle(.plain)
            }

            if store.state.customSounds.isEmpty {
                Text("尚未加入自訂音訊。可錄一段「別再滑了！」吐槽語音，或匯入 MP3 / M4A / WAV 迷因音效。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            } else {
                Toggle("隨機輪播自訂音檔（絕不連播兩次相同）", isOn: Binding(
                    get: { settings.customSoundShuffleEnabled },
                    set: { val in
                        updateSettings {
                            $0.customSoundShuffleEnabled = val
                            $0.soundProfile = .customAudio
                        }
                    }
                ))
                .font(IsleTheme.body(14))
                .foregroundStyle(IsleTheme.ivoryInk)
                .tint(IsleTheme.kodakGold)

                VStack(alignment: .leading, spacing: 6) {
                    Text("每遍播放間隔停頓")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                    Picker("循環停頓", selection: Binding(
                        get: { settings.customLoopPauseSeconds },
                        set: { val in updateSettings { $0.customLoopPauseSeconds = val } }
                    )) {
                        Text("無停頓").tag(0.0)
                        Text("0.8 秒").tag(0.8)
                        Text("1.2 秒").tag(1.2)
                        Text("2.0 秒").tag(2.0)
                    }
                    .pickerStyle(.segmented)
                }

                VStack(spacing: 0) {
                    ForEach(store.state.customSounds) { item in
                        let isSelected = settings.soundProfile == .customAudio
                            && (settings.customSoundShuffleEnabled || settings.selectedCustomSoundID == item.id)
                        let previewingThis = audio.isPreviewing && audio.activeCustomSoundID == item.id

                        HStack(spacing: 10) {
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                updateSettings {
                                    $0.soundProfile = .customAudio
                                    $0.selectedCustomSoundID = item.id
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(isSelected ? IsleTheme.kodakGold : IsleTheme.silverHalideSecondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name)
                                            .font(IsleTheme.body(14, weight: .semibold))
                                            .foregroundStyle(IsleTheme.ivoryInk)
                                        HStack(spacing: 6) {
                                            Text(item.source.badgeLabel)
                                                .font(IsleTheme.eyebrow(9, weight: .bold))
                                                .foregroundStyle(IsleTheme.patinaGreen)
                                            Text(item.formattedDuration)
                                                .font(IsleTheme.numeric(11))
                                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                if previewingThis {
                                    audio.stop(restoreVolume: false)
                                } else {
                                    audio.previewCustomSound(item, settings: settings, duration: 8.0)
                                }
                            } label: {
                                Image(systemName: previewingThis ? "stop.fill" : "play.fill")
                                    .font(.caption)
                                    .foregroundStyle(IsleTheme.cinemaObsidian)
                                    .frame(width: 28, height: 28)
                                    .background(previewingThis ? IsleTheme.safelightRed : IsleTheme.kodakGold)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                store.deleteCustomSound(id: item.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 10)
                        EditorialRule()
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $showAudioImporter,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            do {
                guard let url = try result.get().first else { return }
                let item = try CustomAudioRecorder.shared.importAudioFile(from: url)
                store.addCustomSound(item, selectImmediately: true)
            } catch {
                audioErrorMessage = "這個檔案無法當作警報音：\(error.localizedDescription)"
            }
        }
        .alert("音效匯入失敗", isPresented: Binding(
            get: { audioErrorMessage != nil },
            set: { if !$0 { audioErrorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(audioErrorMessage ?? "")
        }
    }

    // MARK: - 2. Custom Backdrop (L2+ Social-Death Media Projector)

    private var customBackdropSection: some View {
        let backdropEnabled = settings.customBackdropEnabled

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "BACKDROP",
                title: "L2+ 社死背景投影幕",
                trailing: backdropEnabled ? "投影開啟" : "純暗房底"
            )

            Toggle("破戒畫面背景顯示自訂圖片／動態 GIF", isOn: Binding(
                get: { settings.customBackdropEnabled },
                set: { enabled in
                    HapticAlarmEngine.shared.playHardwareClick()
                    updateSettings {
                        $0.customBackdropEnabled = enabled
                        if enabled && !$0.extremeRedWashEnabled {
                            $0.theme = .customMedia
                        } else if !enabled && $0.theme == .customMedia {
                            $0.theme = $0.extremeRedWashEnabled ? .redAlert : .clinicalAudit
                        }
                    }
                }
            ))
            .font(IsleTheme.body(14))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.kodakGold)

            HStack(spacing: 10) {
                PhotosPicker(selection: $pickedPhotoItems, maxSelectionCount: 10, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text("相簿選擇照片 / GIF")
                            .font(IsleTheme.body(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(IsleTheme.celluloidSurface)
                    .foregroundStyle(IsleTheme.ivoryInk)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(IsleTheme.hairline, lineWidth: 0.7)
                    )
                }

                Button {
                    showMediaImporter = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                        Text("檔案匯入圖片/GIF")
                            .font(IsleTheme.body(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(IsleTheme.celluloidSurface)
                    .foregroundStyle(IsleTheme.ivoryInk)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(IsleTheme.hairline, lineWidth: 0.7)
                    )
                }
                .buttonStyle(.plain)
            }

            if let mediaErrorMessage {
                Text(mediaErrorMessage)
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.safelightRed)
            }

            if store.state.customMedia.isEmpty {
                Text("尚未上傳圖片或 GIF。可加入梗圖、目標照片或自製警告動圖，在破戒攔截畫面滿版投影。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            } else {
                Picker("播放模式", selection: Binding(
                    get: { settings.customMediaShuffleEnabled },
                    set: { enabled in
                        HapticAlarmEngine.shared.playHardwareClick()
                        updateSettings {
                            $0.customMediaShuffleEnabled = enabled
                            $0.customBackdropEnabled = true
                            if !$0.extremeRedWashEnabled {
                                $0.theme = .customMedia
                            }
                            if enabled && $0.shuffledCustomMediaIDs.isEmpty {
                                $0.shuffledCustomMediaIDs = Set(store.state.customMedia.map(\.id))
                            }
                        }
                    }
                )) {
                    Text("固定單張").tag(false)
                    Text("多張隨機輪播").tag(true)
                }
                .pickerStyle(.segmented)

                if settings.customMediaShuffleEnabled {
                    let validSelectedCount = store.state.customMedia.filter {
                        settings.shuffledCustomMediaIDs.contains($0.id)
                    }.count
                    HStack {
                        Text("已勾選 \(validSelectedCount) / \(store.state.customMedia.count) 張輪播")
                            .font(IsleTheme.numeric(11, weight: .medium))
                            .foregroundStyle(IsleTheme.patinaGreen)
                        Spacer()
                        Button("全選") {
                            updateSettings {
                                $0.shuffledCustomMediaIDs = Set(store.state.customMedia.map(\.id))
                                $0.customBackdropEnabled = true
                            }
                        }
                        .font(IsleTheme.body(12, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)

                        Button("清空") {
                            updateSettings {
                                $0.shuffledCustomMediaIDs.removeAll()
                            }
                        }
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.state.customMedia) { item in
                            let isSelectedSingle = !settings.customMediaShuffleEnabled
                                && settings.selectedCustomMediaID == item.id
                            let isInShufflePool = settings.customMediaShuffleEnabled
                                && settings.shuffledCustomMediaIDs.contains(item.id)
                            let isHighlighted = settings.customBackdropEnabled && (isSelectedSingle || isInShufflePool)

                            ZStack(alignment: .topTrailing) {
                                Button {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    updateSettings {
                                        $0.customBackdropEnabled = true
                                        if $0.customMediaShuffleEnabled {
                                            if $0.shuffledCustomMediaIDs.contains(item.id) {
                                                $0.shuffledCustomMediaIDs.remove(item.id)
                                            } else {
                                                $0.shuffledCustomMediaIDs.insert(item.id)
                                            }
                                        } else {
                                            $0.selectedCustomMediaID = item.id
                                        }
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ZStack(alignment: .topLeading) {
                                            AnimatedMediaView(item: item, maxPixelSize: 360)
                                                .frame(width: 96, height: 118)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 8)
                                                        .strokeBorder(
                                                            isHighlighted ? IsleTheme.kodakGold : IsleTheme.hairline,
                                                            lineWidth: isHighlighted ? 2.2 : 0.6
                                                        )
                                                )

                                            if settings.customMediaShuffleEnabled {
                                                Image(systemName: isInShufflePool ? "checkmark.circle.fill" : "circle")
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(isInShufflePool ? IsleTheme.kodakGold : .white.opacity(0.85))
                                                    .background(Circle().fill(Color.black.opacity(0.55)))
                                                    .padding(5)
                                            } else if isSelectedSingle {
                                                Image(systemName: "pin.circle.fill")
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(IsleTheme.kodakGold)
                                                    .background(Circle().fill(Color.black.opacity(0.55)))
                                                    .padding(5)
                                            }
                                        }

                                        HStack(spacing: 4) {
                                            if item.isGIF {
                                                Text("GIF")
                                                    .font(IsleTheme.eyebrow(8, weight: .bold))
                                                    .foregroundStyle(IsleTheme.patinaGreen)
                                            }
                                            Text(item.name)
                                                .font(IsleTheme.body(11))
                                                .foregroundStyle(IsleTheme.ivoryInk)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 96, alignment: .leading)
                                    }
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.deleteCustomMedia(id: item.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.white)
                                        .background(Circle().fill(Color.black.opacity(0.65)))
                                }
                                .offset(x: -4, y: 4)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("背景顯影透明度")
                            .font(IsleTheme.body(13))
                            .foregroundStyle(IsleTheme.ivoryInk)
                        Spacer()
                        Text("\(Int(round(settings.customMediaOpacity * 100)))%")
                            .font(IsleTheme.numeric(12, weight: .semibold))
                            .foregroundStyle(IsleTheme.kodakGold)
                    }
                    Slider(
                        value: Binding(
                            get: { settings.customMediaOpacity },
                            set: { v in updateSettings { $0.customMediaOpacity = v } }
                        ),
                        in: 0.25...0.85,
                        step: 0.05
                    )
                    .tint(IsleTheme.kodakGold)
                }
            }
        }
        .fileImporter(
            isPresented: $showMediaImporter,
            allowedContentTypes: [.image, .gif],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                mediaErrorMessage = nil
                for url in urls {
                    do {
                        let item = try CustomMediaManager.importMediaFile(from: url)
                        store.addCustomMedia(item, selectImmediately: !settings.customMediaShuffleEnabled)
                    } catch {
                        mediaErrorMessage = "圖片匯入失敗：\(error.localizedDescription)"
                    }
                }
            }
        }
    }

    // MARK: - 3. Built-in Standard & Opt-In Extreme Audio

    private var builtInAudioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "ACOUSTIC",
                title: "內建清醒警報音",
                trailing: audio.isHeadphoneConnected ? "耳機已連線" : "揚聲器"
            )

            OscilloscopeView(
                level: audio.currentMeterLevel,
                color: IsleTheme.kodakGold,
                active: audio.isPlaying
            )
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(IsleTheme.celluloidSurface)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(IsleTheme.hairline, lineWidth: 0.6)
            )

            VStack(spacing: 0) {
                ForEach(AlarmSoundProfile.standardBuiltInProfiles) { profile in
                    soundProfileRow(profile, locked: false)
                    EditorialRule()
                }
            }

            DisclosureGroup(isExpanded: $showExtremeSection) {
                VStack(alignment: .leading, spacing: 10) {
                    if !settings.extremeModeUnlocked {
                        Text("包含較尖銳高頻警笛與強化紅光視覺。為避免誘發驚嚇恐懼症，預設已上鎖。")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)

                        Button {
                            pendingExtremeSound = nil
                            showExtremeWarning = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "lock.fill")
                                Text("查看風險說明並解鎖極端警笛")
                            }
                            .font(IsleTheme.body(13, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(IsleTheme.safelightRed.opacity(0.14))
                            .foregroundStyle(IsleTheme.safelightRed)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Toggle("L2+ 強化暗房紅光警戒背景（可與自訂圖片共存）", isOn: Binding(
                            get: { settings.extremeRedWashEnabled },
                            set: { on in
                                updateSettings {
                                    $0.extremeRedWashEnabled = on
                                    if on && !$0.customBackdropEnabled {
                                        $0.theme = .redAlert
                                    } else if !on && $0.theme == .redAlert {
                                        $0.theme = $0.customBackdropEnabled ? .customMedia : .clinicalAudit
                                    }
                                }
                            }
                        ))
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.ivoryInk)
                        .tint(IsleTheme.safelightRed)

                        ForEach(AlarmSoundProfile.extremeBuiltInProfiles) { profile in
                            soundProfileRow(profile, locked: false)
                            EditorialRule()
                        }

                        Button("重新上鎖極端模組") {
                            store.relockExtremeMode()
                        }
                        .font(IsleTheme.body(12, weight: .medium))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                }
                .padding(.top, 8)
            } label: {
                HStack {
                    Text("極端高壓警笛模組（選配）")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(settings.extremeModeUnlocked ? IsleTheme.safelightRed : IsleTheme.silverHalideSecondary)
                    Spacer()
                    Text(settings.extremeModeUnlocked ? "UNLOCKED" : "LOCKED")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(settings.extremeModeUnlocked ? IsleTheme.safelightRed : IsleTheme.silverHalideSecondary)
                }
            }
            .tint(IsleTheme.silverHalideSecondary)
        }
    }

    private func soundProfileRow(_ profile: AlarmSoundProfile, locked: Bool) -> some View {
        let selected = settings.soundProfile == profile
        let previewingThis = audio.isPreviewing && audio.activeProfile == profile

        return HStack(spacing: 10) {
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                if locked {
                    pendingExtremeSound = profile
                    showExtremeWarning = true
                } else {
                    updateSettings { $0.soundProfile = profile }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                        .foregroundStyle(selected ? (profile.isExtreme ? IsleTheme.safelightRed : IsleTheme.kodakGold) : IsleTheme.silverHalideSecondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.displayName)
                            .font(IsleTheme.body(14, weight: .semibold))
                            .foregroundStyle(IsleTheme.ivoryInk)
                        Text(profile.technicalTag)
                            .font(IsleTheme.eyebrow(9, weight: .medium))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            Button {
                if previewingThis {
                    audio.stop(restoreVolume: false)
                } else {
                    audio.preview(profile: profile, settings: settings, duration: 3.0)
                }
            } label: {
                Image(systemName: previewingThis ? "stop.fill" : "play.fill")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.cinemaObsidian)
                    .frame(width: 28, height: 28)
                    .background(previewingThis ? IsleTheme.safelightRed : IsleTheme.kodakGold)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 10)
    }

    // MARK: - 4. Warning Quote Bank & Custom Quotes

    private var quoteBankSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("QUOTES", title: "破戒語錄詞庫（隨機抽句）")

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                ForEach(WarningCopyCategory.allCases) { category in
                    let enabled = settings.enabledQuoteCategories.contains(category)
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        updateSettings {
                            if enabled {
                                $0.enabledQuoteCategories.remove(category)
                            } else {
                                $0.enabledQuoteCategories.insert(category)
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                            Text(category.displayName)
                                .font(IsleTheme.body(12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(enabled ? IsleTheme.kodakGold.opacity(0.18) : IsleTheme.celluloidSurface)
                        .foregroundStyle(enabled ? IsleTheme.kodakGold : IsleTheme.silverHalideSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(enabled ? IsleTheme.kodakGold.opacity(0.45) : IsleTheme.hairline, lineWidth: 0.7)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if let firstEnabled = WarningCopyCategory.allCases.first(where: { settings.enabledQuoteCategories.contains($0) }),
               let sample = firstEnabled.quotes.first {
                Text("詞庫範例（\(firstEnabled.displayName)）：「\(sample)」")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }

            HStack(spacing: 8) {
                TextField("新增給未來自己的自訂提醒句...", text: $newCustomQuote)
                    .font(IsleTheme.body(13))
                    .padding(10)
                    .background(IsleTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(IsleTheme.hairline, lineWidth: 0.6))
                Button("加入") {
                    let trimmed = newCustomQuote.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    HapticAlarmEngine.shared.playSuccessPulse()
                    updateSettings { $0.customQuotes.insert(trimmed, at: 0) }
                    newCustomQuote = ""
                }
                .font(IsleTheme.body(13, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(IsleTheme.kodakGold)
                .foregroundStyle(IsleTheme.cinemaObsidian)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .disabled(newCustomQuote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            ForEach(Array(settings.customQuotes.enumerated()), id: \.offset) { index, quote in
                HStack {
                    Text("「\(quote)」")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.ivoryInk)
                    Spacer()
                    Button(role: .destructive) {
                        updateSettings {
                            if index < $0.customQuotes.count {
                                $0.customQuotes.remove(at: index)
                            }
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption2)
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                }
                .padding(9)
                .background(IsleTheme.celluloidSurface)
                .clipShape(RoundedRectangle(cornerRadius: 7))
            }
        }
    }

    // MARK: - 5. Output, Cooling-Off Silence & Timing Controls

    private var headphonePolicySelection: HeadphonePolicy {
        if settings.headphoneAutoSilentHaptic { return .silentHaptic }
        if settings.headphoneSafetyCap { return .safeCap }
        return .fullVolume
    }

    private var audioPhysicsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("OUTPUT & SAFETY", title: "聲學優先權與防社死靜音保護")

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("警報輸出音量")
                        .font(IsleTheme.body(14, weight: .medium))
                        .foregroundStyle(IsleTheme.ivoryInk)
                    Spacer()
                    Text("\(Int(settings.alarmVolume * 100))%")
                        .font(IsleTheme.numeric(13, weight: .bold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
                Slider(
                    value: Binding(
                        get: { settings.alarmVolume },
                        set: { v in updateSettings { $0.alarmVolume = v } }
                    ),
                    in: 0.15...1.0,
                    step: 0.05
                )
                .tint(IsleTheme.kodakGold)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("配戴耳機／藍牙時")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                Picker("耳機行為", selection: Binding(
                    get: { headphonePolicySelection },
                    set: { policy in
                        HapticAlarmEngine.shared.playHardwareClick()
                        updateSettings {
                            switch policy {
                            case .silentHaptic:
                                $0.headphoneAutoSilentHaptic = true
                                $0.headphoneSafetyCap = true
                            case .safeCap:
                                $0.headphoneAutoSilentHaptic = false
                                $0.headphoneSafetyCap = true
                            case .fullVolume:
                                $0.headphoneAutoSilentHaptic = false
                                $0.headphoneSafetyCap = false
                            }
                        }
                    }
                )) {
                    ForEach(HeadphonePolicy.allCases) { policy in
                        Text(policy.rawValue).tag(policy)
                    }
                }
                .pickerStyle(.segmented)
            }

            Toggle("開始冷靜練習／答閃卡／打字時自動靜音（畫面保持鎖定）", isOn: binding(\.autoSilenceOnEngagement))
                .font(IsleTheme.body(14))
                .foregroundStyle(IsleTheme.ivoryInk)
                .tint(IsleTheme.kodakGold)

            VStack(alignment: .leading, spacing: 6) {
                Text("單次引爆最長響鈴（避免開會或離座持續外放）")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                Picker("最長響鈴", selection: binding(\.maxAlarmBurstSeconds)) {
                    Text("6 秒").tag(6.0)
                    Text("10 秒").tag(10.0)
                    Text("20 秒").tag(20.0)
                    Text("不限").tag(0.0)
                }
                .pickerStyle(.segmented)
            }

            EditorialRule()

            VStack(spacing: 12) {
                Toggle("無視靜音鍵強制發聲（鬧鐘級通道）", isOn: binding(\.bypassSilentSwitch))
                Toggle("嘗試調高系統媒體音量（依 iOS 版本支援）", isOn: binding(\.boostSystemVolume))
                Toggle("關閉警報後自動還原原本音量", isOn: binding(\.restoreOriginalVolumeOnDismiss))
                Toggle("CoreHaptics 觸覺提醒震動", isOn: binding(\.hapticsEnabled))
            }
            .font(IsleTheme.body(14))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.kodakGold)

            VStack(alignment: .leading, spacing: 6) {
                Text("L0–L1 手滑誤觸緩衝窗（L2+ 則使用 2.0s 社死倒數）")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                Picker("緩衝窗", selection: binding(\.graceWindowSeconds)) {
                    Text("立即 (0s)").tag(0.0)
                    Text("0.8 秒").tag(0.8)
                    Text("1.5 秒").tag(1.5)
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("音量漸強曲線（建議保留 2s 避免跳嚇）")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                Picker("漸強", selection: binding(\.rampUpSeconds)) {
                    Text("瞬間").tag(0.0)
                    Text("2 秒漸強").tag(2.0)
                    Text("4 秒漸強").tag(4.0)
                }
                .pickerStyle(.segmented)
            }
        }
    }

    // MARK: - 6. Live Rehearsal (L1 - L4)

    private var liveRehearsalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("LIVE REHEARSAL", title: "全螢幕實戰試拉預覽", trailing: "L\(selectedTestLevel)")

            Picker("試拉等級", selection: $selectedTestLevel) {
                Text("L1 輕拍提醒").tag(1)
                Text("L2 引爆").tag(2)
                Text("L3 燒熔").tag(3)
                Text("L4 鎖死").tag(4)
            }
            .pickerStyle(.segmented)

            Button {
                HapticAlarmEngine.shared.playWarningBump()
                coordinator.triggerTestCinemaBreach(level: selectedTestLevel)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.square.fill")
                    Text("實戰試拉 L\(selectedTestLevel) 攔截畫面")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle(
                fill: selectedTestLevel >= 3 ? IsleTheme.safelightRed : IsleTheme.kodakGold,
                foreground: selectedTestLevel >= 3 ? .white : IsleTheme.cinemaObsidian
            ))
        }
    }

    // MARK: - Helpers

    private func updateSettings(_ mutate: (inout AlarmSettings) -> Void) {
        var copy = store.state.alarmSettings
        mutate(&copy)
        store.updateAlarmSettings(copy)
    }

    private func binding<T>(_ keyPath: WritableKeyPath<AlarmSettings, T>) -> Binding<T> {
        Binding(
            get: { store.state.alarmSettings[keyPath: keyPath] },
            set: { newValue in
                updateSettings { $0[keyPath: keyPath] = newValue }
            }
        )
    }

    private func handlePickedPhotoItems(_ items: [PhotosPickerItem]) async {
        if !items.isEmpty { mediaErrorMessage = nil }
        for (idx, item) in items.enumerated() {
            do {
                if let data = try await item.loadTransferable(type: Data.self) {
                    let suffix = items.count > 1 ? " #\(idx + 1)" : ""
                    let saved = try CustomMediaManager.saveMediaData(data, suggestedName: "相簿媒體\(suffix)")
                    store.addCustomMedia(saved, selectImmediately: !settings.customMediaShuffleEnabled)
                }
            } catch {
                mediaErrorMessage = "無法載入選取的圖片：\(error.localizedDescription)"
            }
        }
        pickedPhotoItems = []
    }
}
