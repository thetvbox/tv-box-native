import Foundation
import ImageIO

/// Turns whatever the member brought into a tracker's history, a table, or text, by what's inside rather than its name.
nonisolated struct DocumentReader: Sendable {
    let vision: any DocumentVision

    @concurrent
    func read(_ input: ImportInput) async -> ImportDocument {
        switch input {
        case let .text(text): return Self.classify(text)
        case let .image(data): return await read(picture: data)
        case let .file(name, data): return await read(file: data, named: name)
        }
    }

    private func read(picture data: Data) async -> ImportDocument {
        .picture(Picture(data: data, text: await vision.text(inImage: data)))
    }

    private func read(file data: Data, named name: String) async -> ImportDocument {
        if let archive = ZipArchive(data) { return await read(archive: archive, named: name, data: data) }
        if data.starts(with: FileSignature.pdf) { return Self.classify(await vision.text(inPDF: data)) }
        if FileSignature.isImage(data) { return await read(picture: data) }
        if let text = TextDecoding.string(from: data), !text.hasPrefix(FileSignature.rtf) {
            if let history = KnownHistory.read(text: text, data: data) { return .history(history) }
            if let rows = JSONTable.rows(from: data) { return .table(rows) }
            return HTMLText.isHTML(text) ? Self.classify(HTMLText.plain(text)) : Self.tableOrText(text)
        }
        return Self.classify(await vision.text(previewing: data, named: name))
    }

    /// A tracker's zipped export, an Excel or Word file, or a zip holding a readable file.
    private func read(archive: ZipArchive, named name: String, data: Data) async -> ImportDocument {
        if let tracking = archive.paths.first(where: KnownHistory.isTVTimeTracking), let csv = archive.contents(of: tracking),
           let text = TextDecoding.string(from: csv), let history = KnownHistory.read(text: text, data: csv) {
            return .history(history)
        }
        if let rows = SpreadsheetReader.rows(in: archive) { return .table(rows) }
        if let text = WordReader.text(in: archive) { return Self.classify(text) }
        for path in archive.paths where FileSignature.readableInside.contains((path as NSString).pathExtension.lowercased()) {
            if let inner = archive.contents(of: path) { return await read(file: inner, named: path) }
        }
        return Self.classify(await vision.text(previewing: data, named: name))
    }

    /// A tracker's history, a table when most lines split into the same number of fields, or else plain text.
    static func classify(_ text: String) -> ImportDocument {
        if let history = KnownHistory.read(text: text, data: Data(text.utf8)) { return .history(history) }
        return tableOrText(text)
    }

    private static func tableOrText(_ text: String) -> ImportDocument {
        for separator in FileSignature.separators {
            let records = CSVTable(text: text, separator: separator).records.filter { $0.contains { !$0.isEmpty } }
            guard records.count >= ImportConstants.fewestTableRows, let width = records.first?.count,
                  width >= ImportConstants.fewestTableColumns else { continue }
            let even = records.count { $0.count == width }
            if Double(even) >= Double(records.count) * ImportConstants.evenRowShare { return .table(records) }
        }
        return .text(text)
    }
}

/// The trackers whose exports TV Box reads exactly, by their contents.
nonisolated enum KnownHistory {
    static func read(text: String, data: Data) -> ImportedHistory? {
        if let first = text.first(where: { !$0.isWhitespace }), ImportConstants.openingBrackets.contains(first) {
            guard let watches = try? TraktHistory.episodes(in: data), !watches.isEmpty else { return nil }
            return ImportedHistory(source: .trakt, watches: watches)
        }
        let table = CSVTable(text: text)
        guard TVTimeHistory.matches(table) else { return nil }
        return ImportedHistory(source: .tvTime, watches: TVTimeHistory.episodes(in: table))
    }

    static func isTVTimeTracking(_ path: String) -> Bool {
        (path as NSString).lastPathComponent.hasPrefix(ImportConstants.tvTimeTrackingFile)
    }
}

/// How a file says what it is in its first bytes.
nonisolated enum FileSignature {
    static let pdf = Data("%PDF".utf8)
    /// Rich text is text, but its words are buried in markup, so a picture of it is read instead.
    static let rtf = "{\\rtf"
    static let separators: [Character] = [",", "\t", ";", "|"]
    static let readableInside: Set<String> = ["csv", "tsv", "txt", "json", "xlsx", "docx", "md"]

    /// PNG, JPEG, GIF, TIFF, BMP, WebP, and HEIC photos and screenshots: anything Image I/O recognizes as a picture.
    static func isImage(_ data: Data) -> Bool {
        CGImageSourceCreateWithData(data as CFData, nil).flatMap(CGImageSourceGetType) != nil
    }
}
