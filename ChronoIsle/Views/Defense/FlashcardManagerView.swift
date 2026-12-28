import SwiftUI
import UIKit
import UniformTypeIdentifiers

public struct FlashcardManagerView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showFileImporter = false
    @State private var showClipboardSheet = false
    @State private var clipboardDeckName = "剪貼簿牌組"
    @State private var clipboardText = ""
    @State private var importNotice: String?
    @State private var showAnki21bGuide = false
    @State private var importErrorDetail: String?

    public init() {}

    public var body: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "DECKS",
                    title: "多來源閃卡贖回庫",
                    trailing: "共 \(store.state.flashcardDecks.count) 組"
                )

                Text("支援匯入 Anki `.apkg` / `.txt`、Quizlet `.tsv`、Big5/UTF-8 `.csv`、Obsidian `.md`（`::`）或直接從剪貼簿貼上。L3 破戒可答對 3 張到期卡贖回。")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.silverHalideSecondary)

                HStack(spacing: 10) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showFileImporter = true
                    } label: {
                        Label("匯入檔案 (.apkg/csv/md)", systemImage: "doc.badge.plus")
                            .font(IsleTheme.mono(11, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(IsleTheme.kodakGold)
                            .foregroundStyle(IsleTheme.cinemaObsidian)
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        if let paste = UIPasteboard.general.string {
                            clipboardText = paste
                        }
                        importErrorDetail = nil
                        showClipboardSheet = true
                    } label: {
                        Label("剪貼簿貼上", systemImage: "doc.on.clipboard")
                            .font(IsleTheme.mono(11, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(IsleTheme.elevatedReel)
                            .foregroundStyle(IsleTheme.ivoryInk)
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }

                if let importNotice {
                    Text(importNotice)
                        .font(IsleTheme.mono(11, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }

                if let importErrorDetail {
                    Text(importErrorDetail)
                        .font(.caption)
                        .foregroundStyle(IsleTheme.safelightRed)
                }

                if store.state.flashcardDecks.isEmpty {
                    Text("尚未匯入任何閃卡牌組。")
                        .font(.subheadline)
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                } else {
                    ForEach(store.state.flashcardDecks) { deck in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(deck.name)
                                    .font(IsleTheme.rounded(14, weight: .bold))
                                    .foregroundStyle(IsleTheme.ivoryInk)
                                Text("\(deck.sourceType.displayName) · \(deck.cards.count) 張卡 · \(deck.dueCount()) 張待複習")
                                    .font(IsleTheme.mono(10))
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                store.deleteFlashcardDeck(id: deck.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                            }
                        }
                        .padding(10)
                        .background(IsleTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.data, .commaSeparatedText, .tabSeparatedText, .plainText],
            allowsMultipleSelection: false
        ) { result in
            handleFileImportResult(result)
        }
        .sheet(isPresented: $showClipboardSheet) {
            clipboardImportSheet
        }
        .alert("需要勾選 Anki 舊版匯出相容格式", isPresented: $showAnki21bGuide) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text(FlashcardImportError.unsupportedAnki21bFormat.localizedDescription)
        }
    }

    private var clipboardImportSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("牌組名稱", text: $clipboardDeckName)
                    .textFieldStyle(.roundedBorder)

                Text("每行一張卡，支援 Tab、`::`（Obsidian）或 `;` 分隔正面與背面：")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.silverHalideSecondary)

                TextEditor(text: $clipboardText)
                    .font(IsleTheme.mono(12))
                    .frame(minHeight: 200)
                    .padding(6)
                    .background(IsleTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                if let importErrorDetail {
                    Text(importErrorDetail)
                        .font(.caption)
                        .foregroundStyle(IsleTheme.safelightRed)
                }

                Button {
                    do {
                        let parsed = try FlashcardImporter.parseDelimitedText(
                            clipboardText,
                            delimiter: nil,
                            deckName: clipboardDeckName,
                            sourceType: .clipboard
                        )
                        store.addOrMergeFlashcardDeck(
                            name: parsed.deckName,
                            sourceType: parsed.sourceType,
                            cards: parsed.cards
                        )
                        importNotice = "已匯入「\(parsed.deckName)」共 \(parsed.cards.count) 張卡"
                        importErrorDetail = nil
                        showClipboardSheet = false
                    } catch {
                        importErrorDetail = error.localizedDescription
                    }
                } label: {
                    Text("確認匯入閃卡")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())
                .disabled(clipboardText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()
            }
            .padding(16)
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("從剪貼簿匯入閃卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showClipboardSheet = false }
                }
            }
        }
    }

    private func handleFileImportResult(_ result: Result<[URL], Error>) {
        importNotice = nil
        let url: URL
        switch result {
        case .success(let urls):
            guard let first = urls.first else { return }
            url = first
        case .failure(let error):
            importErrorDetail = "無法開啟檔案：\(error.localizedDescription)"
            return
        }
        do {
            let parsed = try FlashcardImporter.importFile(at: url)
            store.addOrMergeFlashcardDeck(
                name: parsed.deckName,
                sourceType: parsed.sourceType,
                cards: parsed.cards
            )
            importNotice = "已匯入「\(parsed.deckName)」\(parsed.cards.count) 張卡（略過重複 \(parsed.skippedDuplicates)）"
            importErrorDetail = nil
        } catch let err as FlashcardImportError where err == .unsupportedAnki21bFormat {
            importErrorDetail = err.localizedDescription
            showAnki21bGuide = true
        } catch {
            importErrorDetail = error.localizedDescription
        }
    }
}
