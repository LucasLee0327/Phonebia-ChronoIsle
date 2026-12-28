import Foundation
import SQLite3
import ZIPFoundation

public enum FlashcardImportError: LocalizedError, Equatable {
    case unsupportedAnki21bFormat
    case invalidArchive(String)
    case unreadableEncoding
    case noCardsFound

    public var errorDescription: String? {
        switch self {
        case .unsupportedAnki21bFormat:
            return "偵測到新版 Anki（2.1.50+）壓縮格式（collection.anki21b）。請在 Anki 匯出牌組時勾選「支援舊版 Anki（Support older Anki versions）」，或改匯出純文字（.txt）後重新匯入。"
        case .invalidArchive(let detail):
            return "無法解析牌組檔案：\(detail)"
        case .unreadableEncoding:
            return "無法辨識檔案文字編碼（請確認為 UTF-8、Big5/CP950 或 UTF-16）。"
        case .noCardsFound:
            return "檔案中找不到有效的正面／背面閃卡內容。"
        }
    }
}

public struct FlashcardImportResult: Equatable, Sendable {
    public let deckName: String
    public let sourceType: FlashcardSourceType
    public let cards: [Flashcard]
    public let skippedDuplicates: Int
    public let extractedMediaCount: Int

    public init(
        deckName: String,
        sourceType: FlashcardSourceType,
        cards: [Flashcard],
        skippedDuplicates: Int = 0,
        extractedMediaCount: Int = 0
    ) {
        self.deckName = deckName
        self.sourceType = sourceType
        self.cards = cards
        self.skippedDuplicates = skippedDuplicates
        self.extractedMediaCount = extractedMediaCount
    }
}

public enum FlashcardImporter {
    // MARK: - Unified File Entry

    public static func importFile(
        at securityScopedURL: URL,
        mediaDestinationDirectory: URL? = nil
    ) throws -> FlashcardImportResult {
        let accessed = securityScopedURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                securityScopedURL.stopAccessingSecurityScopedResource()
            }
        }

        let ext = securityScopedURL.pathExtension.lowercased()
        let baseName = securityScopedURL.deletingPathExtension().lastPathComponent
        let deckName = baseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "匯入牌組" : baseName

        switch ext {
        case "apkg":
            return try importAnkiAPKG(from: securityScopedURL, mediaDestinationDirectory: mediaDestinationDirectory)
        case "csv":
            let data = try Data(contentsOf: securityScopedURL)
            return try parseCSVData(data, deckName: deckName, isTSV: false)
        case "tsv":
            let data = try Data(contentsOf: securityScopedURL)
            return try parseCSVData(data, deckName: deckName, isTSV: true)
        case "md", "markdown":
            let data = try Data(contentsOf: securityScopedURL)
            guard let text = decodeTextWithTraditionalChineseFallback(data) else {
                throw FlashcardImportError.unreadableEncoding
            }
            return try parseMarkdown(text, deckName: deckName)
        default:
            let data = try Data(contentsOf: securityScopedURL)
            guard let text = decodeTextWithTraditionalChineseFallback(data) else {
                throw FlashcardImportError.unreadableEncoding
            }
            return try parseDelimitedText(text, delimiter: nil, deckName: deckName, sourceType: .ankiText)
        }
    }

    // MARK: - Encoding Detection (UTF-8 BOM -> UTF-8 -> Big5/HKSCS -> CP950)

    public static func decodeTextWithTraditionalChineseFallback(_ data: Data) -> String? {
        // Excel「Unicode 文字」是帶 BOM 的 UTF-16，先認 BOM 才不會被當成 Big5 亂碼。
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let utf16 = String(data: data, encoding: .utf16) {
            return utf16.hasPrefix("\u{FEFF}") ? String(utf16.dropFirst()) : utf16
        }
        if let utf8 = String(data: data, encoding: .utf8) {
            if utf8.hasPrefix("\u{FEFF}") {
                return String(utf8.dropFirst())
            }
            return utf8
        }

        let encodings: [CFStringEncodings] = [
            .big5_HKSCS_1999,
            .dosChineseTrad,
            .big5
        ]
        for cfEnc in encodings {
            let nsEnc = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(cfEnc.rawValue))
            let swiftEnc = String.Encoding(rawValue: nsEnc)
            if let decoded = String(data: data, encoding: swiftEnc) {
                return decoded
            }
        }

        if let utf16 = String(data: data, encoding: .utf16) {
            return utf16
        }
        return nil
    }

    // MARK: - RFC 4180 CSV / TSV Parser

    public static func parseRFC4180Rows(from text: String, separator: Character = ",") -> [[String]] {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false

        let chars = Array(normalized)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        currentField.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    currentField.append(ch)
                }
            } else {
                if ch == "\"" {
                    inQuotes = true
                } else if ch == separator {
                    currentRow.append(currentField)
                    currentField = ""
                } else if ch == "\n" || ch == "\r" || ch == "\r\n" {
                    currentRow.append(currentField)
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                } else {
                    currentField.append(ch)
                }
            }
            i += 1
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            rows.append(currentRow)
        }

        return rows.filter { row in
            row.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
    }

    public static func parseCSVData(
        _ data: Data,
        deckName: String,
        isTSV: Bool = false
    ) throws -> FlashcardImportResult {
        guard let text = decodeTextWithTraditionalChineseFallback(data) else {
            throw FlashcardImportError.unreadableEncoding
        }
        let separator: Character = isTSV ? "\t" : ","
        var rows = parseRFC4180Rows(from: text, separator: separator)
        if let first = rows.first, first.count >= 2, isHeaderRow(first[0], first[1]) {
            rows.removeFirst()
        }

        let sourceType: FlashcardSourceType = isTSV ? .quizletTSV : .csv
        var cards: [Flashcard] = []
        var seen = Set<String>()
        var skippedDuplicates = 0

        for row in rows where row.count >= 2 {
            let front = stripHTMLAndSoundTags(row[0])
            let back = stripHTMLAndSoundTags(row[1])
            guard !front.isEmpty && !back.isEmpty else { continue }
            let key = "\(front.lowercased())::\(back.lowercased())"
            if seen.contains(key) {
                skippedDuplicates += 1
                continue
            }
            seen.insert(key)
            cards.append(Flashcard(front: front, back: back, sourceType: sourceType))
        }

        guard !cards.isEmpty else { throw FlashcardImportError.noCardsFound }
        return FlashcardImportResult(
            deckName: deckName,
            sourceType: sourceType,
            cards: cards,
            skippedDuplicates: skippedDuplicates
        )
    }

    // MARK: - Anki .txt / Delimited / Clipboard

    public static func parseDelimitedText(
        _ text: String,
        delimiter: Character? = nil,
        deckName: String = "文字匯入牌組",
        sourceType: FlashcardSourceType = .ankiText
    ) throws -> FlashcardImportResult {
        let lines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")

        var detectedDelimiter = delimiter
        if detectedDelimiter == nil {
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
                if trimmed.contains("\t") { detectedDelimiter = "\t"; break }
                if trimmed.contains("::") {
                    return try parseMarkdown(text, deckName: deckName, sourceTypeOverride: sourceType)
                }
                if trimmed.contains(";") { detectedDelimiter = ";"; break }
            }
        }
        let sep = detectedDelimiter ?? "\t"

        var cards: [Flashcard] = []
        var seen = Set<String>()
        var skippedDuplicates = 0

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }

            let parts = rawLine.split(separator: sep, maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2 else { continue }
            let front = stripHTMLAndSoundTags(parts[0])
            let back = stripHTMLAndSoundTags(parts[1])
            guard !front.isEmpty && !back.isEmpty else { continue }

            let key = "\(front.lowercased())::\(back.lowercased())"
            if seen.contains(key) {
                skippedDuplicates += 1
                continue
            }
            seen.insert(key)
            cards.append(Flashcard(front: front, back: back, sourceType: sourceType))
        }

        guard !cards.isEmpty else { throw FlashcardImportError.noCardsFound }
        return FlashcardImportResult(
            deckName: deckName,
            sourceType: sourceType,
            cards: cards,
            skippedDuplicates: skippedDuplicates
        )
    }

    // MARK: - Obsidian / RemNote Markdown

    public static func parseMarkdown(
        _ text: String,
        deckName: String = "Markdown 牌組",
        sourceTypeOverride: FlashcardSourceType = .markdown
    ) throws -> FlashcardImportResult {
        let lines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")

        var cards: [Flashcard] = []
        var seen = Set<String>()
        var skippedDuplicates = 0

        var pendingQuestion: String?
        var pendingAnswerLines: [String] = []

        func flushQA() {
            defer {
                pendingQuestion = nil
                pendingAnswerLines = []
            }
            guard let q = pendingQuestion else { return }
            let front = stripHTMLAndSoundTags(q)
            let back = stripHTMLAndSoundTags(pendingAnswerLines.joined(separator: "\n"))
            guard !front.isEmpty && !back.isEmpty else { return }
            let key = "\(front.lowercased())::\(back.lowercased())"
            if seen.contains(key) {
                skippedDuplicates += 1
                return
            }
            seen.insert(key)
            cards.append(Flashcard(front: front, back: back, sourceType: sourceTypeOverride))
        }

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)

            if let range = trimmed.range(of: "::") ?? trimmed.range(of: ">>") {
                flushQA()
                let front = stripHTMLAndSoundTags(String(trimmed[..<range.lowerBound]))
                let back = stripHTMLAndSoundTags(String(trimmed[range.upperBound...]))
                guard !front.isEmpty && !back.isEmpty else { continue }
                let key = "\(front.lowercased())::\(back.lowercased())"
                if seen.contains(key) {
                    skippedDuplicates += 1
                    continue
                }
                seen.insert(key)
                cards.append(Flashcard(front: front, back: back, sourceType: sourceTypeOverride))
                continue
            }

            if trimmed.hasPrefix("Q:") || trimmed.hasPrefix("Q：") {
                flushQA()
                pendingQuestion = String(trimmed.dropFirst(2))
            } else if (trimmed.hasPrefix("A:") || trimmed.hasPrefix("A：")) && pendingQuestion != nil {
                pendingAnswerLines.append(String(trimmed.dropFirst(2)))
            } else if pendingQuestion != nil && !pendingAnswerLines.isEmpty && !trimmed.isEmpty {
                pendingAnswerLines.append(trimmed)
            } else if trimmed.isEmpty && !pendingAnswerLines.isEmpty {
                flushQA()
            }
        }
        flushQA()

        guard !cards.isEmpty else { throw FlashcardImportError.noCardsFound }
        return FlashcardImportResult(
            deckName: deckName,
            sourceType: sourceTypeOverride,
            cards: cards,
            skippedDuplicates: skippedDuplicates
        )
    }

    // MARK: - Anki .apkg (Zero-C Streaming Unzip + SQLite3)

    public static func importAnkiAPKG(
        from fileURL: URL,
        mediaDestinationDirectory: URL? = nil
    ) throws -> FlashcardImportResult {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("anki_apkg_\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempDir) }

        do {
            try fm.unzipItem(at: fileURL, to: tempDir)
        } catch {
            throw FlashcardImportError.invalidArchive(error.localizedDescription)
        }

        let anki21 = tempDir.appendingPathComponent("collection.anki21")
        let anki2 = tempDir.appendingPathComponent("collection.anki2")
        let anki21b = tempDir.appendingPathComponent("collection.anki21b")

        let dbURL: URL
        if fm.fileExists(atPath: anki21.path) {
            dbURL = anki21
        } else if fm.fileExists(atPath: anki21b.path) {
            // 新版 Anki 會附一個只含「請更新 Anki」假卡的 collection.anki2，必須先擋下來。
            throw FlashcardImportError.unsupportedAnki21bFormat
        } else if fm.fileExists(atPath: anki2.path) {
            dbURL = anki2
        } else {
            throw FlashcardImportError.invalidArchive("壓縮檔內找不到 Anki 資料庫（collection.anki21 / collection.anki2）")
        }

        // Load media map if present: {"0": "image.png"} -> reverse ["image.png": "0"]
        var reverseMediaMap: [String: String] = [:]
        let mediaMapURL = tempDir.appendingPathComponent("media")
        if let mediaData = try? Data(contentsOf: mediaMapURL),
           let mapObj = try? JSONSerialization.jsonObject(with: mediaData) as? [String: String] {
            for (archiveKey, originalName) in mapObj {
                reverseMediaMap[originalName] = archiveKey
            }
        }

        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            if let db { sqlite3_close(db) }
            throw FlashcardImportError.invalidArchive("無法開啟 Anki SQLite 資料庫")
        }
        defer { sqlite3_close(db) }

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT guid, flds FROM notes", -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw FlashcardImportError.invalidArchive("無法查詢 notes 資料表")
        }
        defer { sqlite3_finalize(stmt) }

        let targetMediaDir = mediaDestinationDirectory ?? FlashcardMediaStorage.mediaDirectory()
        if !fm.fileExists(atPath: targetMediaDir.path) {
            try? fm.createDirectory(at: targetMediaDir, withIntermediateDirectories: true)
        }

        var cards: [Flashcard] = []
        var seenGUIDs = Set<String>()
        var skippedDuplicates = 0
        var extractedMediaCount = 0

        while sqlite3_step(stmt) == SQLITE_ROW {
            let guid = sqlite3_column_text(stmt, 0).map { String(cString: $0) }
            let flds = sqlite3_column_text(stmt, 1).map { String(cString: $0) } ?? ""
            let fields = flds.split(separator: "\u{001f}", omittingEmptySubsequences: false).map(String.init)
            guard fields.count >= 2 else { continue }

            let rawFront = fields[0]
            let rawBack = fields[1]
            let front = stripHTMLAndSoundTags(rawFront)
            let back = stripHTMLAndSoundTags(rawBack)
            guard !front.isEmpty && !back.isEmpty else { continue }

            let dedupKey = guid ?? "\(front.lowercased())::\(back.lowercased())"
            if seenGUIDs.contains(dedupKey) {
                skippedDuplicates += 1
                continue
            }
            seenGUIDs.insert(dedupKey)

            var copiedImageName: String?
            if let imgName = extractFirstImageFilename(from: rawFront),
               let archiveKey = reverseMediaMap[imgName] {
                let sourceMedia = tempDir.appendingPathComponent(archiveKey)
                if fm.fileExists(atPath: sourceMedia.path) {
                    let ext = URL(fileURLWithPath: imgName).pathExtension
                    let safeName = ext.isEmpty ? "anki_\(UUID().uuidString)" : "anki_\(UUID().uuidString).\(ext)"
                    let dest = targetMediaDir.appendingPathComponent(safeName)
                    if (try? fm.copyItem(at: sourceMedia, to: dest)) != nil {
                        copiedImageName = safeName
                        extractedMediaCount += 1
                    }
                }
            }

            cards.append(
                Flashcard(
                    front: front,
                    back: back,
                    frontImagePath: copiedImageName,
                    sourceType: .ankiAPKG,
                    guid: guid
                )
            )
        }

        guard !cards.isEmpty else { throw FlashcardImportError.noCardsFound }
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let deckName = baseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Anki 牌組" : baseName
        return FlashcardImportResult(
            deckName: deckName,
            sourceType: .ankiAPKG,
            cards: cards,
            skippedDuplicates: skippedDuplicates,
            extractedMediaCount: extractedMediaCount
        )
    }

    // MARK: - Text Sanitization Helpers

    public static func stripHTMLAndSoundTags(_ raw: String) -> String {
        var s = raw
        s = s.replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: "\\[sound:[^\\]]+\\]", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "&nbsp;", with: " ")
        s = s.replacingOccurrences(of: "&lt;", with: "<")
        s = s.replacingOccurrences(of: "&gt;", with: ">")
        s = s.replacingOccurrences(of: "&quot;", with: "\"")
        s = s.replacingOccurrences(of: "&#39;", with: "'")
        // &amp; 必須最後處理，否則 "&amp;lt;" 會被解碼兩次。
        s = s.replacingOccurrences(of: "&amp;", with: "&")
        return s
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func extractFirstImageFilename(from html: String) -> String? {
        let pattern = "<img[^>]+src=[\"']([^\"']+)[\"']"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        guard let match = regex.firstMatch(in: html, options: [], range: range),
              match.numberOfRanges >= 2,
              let srcRange = Range(match.range(at: 1), in: html) else {
            return nil
        }
        return String(html[srcRange])
    }

    private static func isHeaderRow(_ col0: String, _ col1: String) -> Bool {
        let a = col0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let b = col1.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let frontHeaders = Set(["front", "question", "q", "正面", "題目"])
        let backHeaders = Set(["back", "answer", "a", "背面", "答案"])
        return frontHeaders.contains(a) && backHeaders.contains(b)
    }
}
