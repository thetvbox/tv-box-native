import Foundation

/// What a table or text says was watched: TV Box's rules settle what they can, and the interpreter reads the rest.
nonisolated struct ClaimReader: Sendable {
    /// Apple Intelligence where the device has it; nil reads with the rules alone.
    let interpreter: (any HistoryInterpreter)?

    func claims(in document: ImportDocument) async -> [WatchClaim] {
        switch document {
        case .history: return []
        case let .table(rows): return await claims(inTable: rows)
        case let .text(text): return await claims(inText: text)
        }
    }

    /// Known column names read every row exactly; else the interpreter names the columns, and failing that rows become lines.
    private func claims(inTable rows: [[String]]) async -> [WatchClaim] {
        if let columns = TableReader.columns(of: rows) { return TableReader.claims(in: rows, columns: columns) }
        let sample = Array(rows.prefix(ImportConstants.sampleRows + 1))
        if let columns = await interpreter?.columns(of: sample), let width = rows.first?.count, columns.fits(width: width) {
            return TableReader.claims(in: rows, columns: columns)
        }
        return await claims(inText: rows.map { $0.filter { !$0.isEmpty }.joined(separator: " ") }.joined(separator: "\n"))
    }

    /// The interpreter reads a chunk at a time, keeping only shows the chunk really names; the rules add any show it missed.
    private func claims(inText text: String) async -> [WatchClaim] {
        let rules = EpisodePatterns.claims(in: text)
        guard let interpreter else { return rules }
        var read: [WatchClaim] = []
        for chunk in Self.chunks(of: text) {
            let named = TitleKey(chunk)
            read += await interpreter.claims(in: chunk).filter { named.contains(TitleKey($0.title)) }
        }
        let covered = Set(read.map { TitleKey($0.title) })
        return read + rules.filter { !covered.contains(TitleKey($0.title)) }
    }

    /// Whole lines, a few thousand characters at a time, so each chunk and its answer fit the on-device model.
    static func chunks(of text: String) -> [String] {
        var chunks: [String] = []
        var current = ""
        for line in text.split(whereSeparator: \.isNewline) where !line.allSatisfy(\.isWhitespace) {
            if !current.isEmpty, current.count + line.count > ImportConstants.chunkCharacters {
                chunks.append(current)
                current = ""
            }
            current += line + "\n"
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }
}

/// A show's name reduced to its letters and digits, so "Shōgun", "SHOGUN" and "shogun." compare equal.
nonisolated struct TitleKey: Hashable, Sendable {
    let words: [String]

    init(_ text: String) {
        words = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacing(/&/, with: " and ")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// The key without a leading "the", which trackers and people drop as often as they keep.
    var withoutArticle: [String] {
        words.first == ImportConstants.article ? Array(words.dropFirst()) : words
    }

    /// Whether another title's words all appear here, in order and side by side.
    func contains(_ other: TitleKey) -> Bool {
        let needle = other.withoutArticle
        guard !needle.isEmpty, needle.count <= words.count else { return false }
        return (0 ... words.count - needle.count).contains { Array(words[$0 ..< $0 + needle.count]) == needle }
    }
}

extension ColumnMap {
    /// Whether every column it names is inside a row this wide.
    nonisolated func fits(width: Int) -> Bool {
        [show, season, episode, code, date].compactMap(\.self).allSatisfy { (0 ..< width).contains($0) }
    }
}
