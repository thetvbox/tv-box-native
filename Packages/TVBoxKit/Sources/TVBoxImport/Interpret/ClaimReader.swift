import Foundation

/// The watches read from a document, and how many rows were left out for not being TV.
nonisolated struct ClaimReading: Equatable, Sendable {
    var claims: [WatchClaim] = []
    var leftOut = 0
}

/// What a table or text says was watched: TV Box's rules settle what they can, and the interpreter reads the rest.
nonisolated struct ClaimReader: Sendable {
    /// Apple Intelligence where the device has it; nil reads with the rules alone.
    let interpreter: (any HistoryInterpreter)?

    func read(_ document: ImportDocument) async -> ClaimReading {
        switch document {
        case .history, .picture: return ClaimReading()
        case let .table(rows): return await read(table: rows)
        case let .text(text): return ClaimReading(claims: await claims(inText: text))
        }
    }

    /// Known column names read every row exactly; else the interpreter names the columns, and failing that rows become lines.
    private func read(table rows: [[String]]) async -> ClaimReading {
        if let columns = TableReader.columns(of: rows) { return TableReader.read(rows, columns: columns) }
        let sample = Array(rows.prefix(ImportConstants.sampleRows + 1))
        if let columns = await interpreter?.columns(of: sample), let width = rows.first?.count, columns.fits(width: width) {
            return TableReader.read(rows, columns: columns)
        }
        let lines = rows.map { $0.filter { !$0.isEmpty }.joined(separator: " ") }
        return ClaimReading(claims: await claims(inText: lines.joined(separator: "\n")))
    }

    /// The rules are exact about any show whose episodes are written out; the interpreter, held to what the text says, reads the others.
    private func claims(inText text: String) async -> [WatchClaim] {
        let rules = EpisodePatterns.claims(in: text)
        guard let interpreter else { return rules }
        let exact = Set(rules.filter { $0.span != .unspecified }.map { TitleKey($0.title) })
        var read: [WatchClaim] = []
        for chunk in Self.chunks(of: text) {
            guard let answer = await interpreter.claims(in: chunk) else { return rules }
            let named = TitleKey(chunk)
            let others = answer.filter { named.contains(TitleKey($0.title)) && !exact.contains(TitleKey($0.title)) }
            read += others.map { $0.backed(by: chunk) }
        }
        let covered = Set(read.map { TitleKey($0.title) })
        return read + rules.filter { !covered.contains(TitleKey($0.title)) }.map { $0.span == .unspecified ? $0.guessed : $0 }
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

    /// Whether two names mean the same show, allowing a slip or two in reading them.
    func isLike(_ other: TitleKey) -> Bool {
        withoutArticle == other.withoutArticle || similarity(to: other) >= ImportConstants.closeName
    }
}

extension ColumnMap {
    /// Whether every column it names is inside a row this wide.
    nonisolated func fits(width: Int) -> Bool {
        [show, season, episode, code, date, kind].compactMap(\.self).allSatisfy { (0 ..< width).contains($0) }
    }
}
