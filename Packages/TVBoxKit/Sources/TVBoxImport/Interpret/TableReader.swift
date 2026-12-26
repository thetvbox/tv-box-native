import Foundation

/// Reads a table row by row once its columns are known, which keeps a spreadsheet of any size exact.
nonisolated enum TableReader {
    /// Which columns hold what, judged by their names and, for codes, by what's in them; nil when there's no show column.
    static func columns(of rows: [[String]]) -> ColumnMap? {
        guard let header = rows.first?.map(normalized) else { return nil }
        let samples = Array(rows.dropFirst().prefix(ImportConstants.sampleRows))
        guard let show = firstIndex(in: header, matching: Names.show) ?? firstIndex(in: header, matching: Names.title) else { return nil }
        let code = header.indices.first { column in
            let codes = samples.count { EpisodePatterns.spans(in: $0[safe: column] ?? "") != nil }
            return column != show && Double(codes) > Double(samples.count) * ImportConstants.codeShare
        }
        var columns = ColumnMap(
            show: show,
            season: firstIndex(in: header, matching: Names.season),
            episode: firstIndex(in: header, matching: Names.episode),
            code: code,
            date: firstIndex(in: header, matching: Names.date)
        )
        columns.kind = firstIndex(in: header, matching: Names.kind)
        return columns
    }

    /// The rows that are TV, as claims; in a history of titles alone, the ones naming no episode are movies and the like.
    static func read(_ rows: [[String]], columns: ColumnMap) -> ClaimReading {
        let body = rows.dropFirst(columns.hasHeader ? 1 : 0)
        let tv = body.filter { row in columns.kind.flatMap { row[safe: $0] }.map(Relevance.isTV(kind:)) ?? true }
        let claims = claims(in: tv, columns: columns)
        let isTitlesOnly = columns.season == nil && columns.episode == nil && columns.code == nil
        let kept = isTitlesOnly && claims.contains { $0.span != .unspecified } ? claims.filter { $0.span != .unspecified } : claims
        return ClaimReading(claims: kept, leftOut: body.count - tv.count + claims.count - kept.count)
    }

    /// One claim per row: its show, the episodes its cells name, and its date.
    private static func claims(in rows: [[String]], columns: ColumnMap) -> [WatchClaim] {
        rows.flatMap { row -> [WatchClaim] in
            guard let title = row[safe: columns.show]?.trimmingCharacters(in: .whitespaces), !title.isEmpty else { return [] }
            let date = columns.date.flatMap { row[safe: $0] }.flatMap { DateText.parse($0) }
            return spans(in: row, columns: columns, title: title).map { WatchClaim(title: $0.title, span: $0.span, watchedAt: date) }
        }
    }

    /// The row's episodes from its season and episode columns, else a code column, else codes written into the title.
    private static func spans(in row: [String], columns: ColumnMap, title: String) -> [(title: String, span: WatchClaim.Span)] {
        let season = columns.season.flatMap { Int(row[safe: $0]?.trimmingCharacters(in: .whitespaces) ?? "") }
        let episodeCell = columns.episode.flatMap { row[safe: $0] } ?? ""
        if let season, let episodes = EpisodePatterns.spans(in: "S\(season) E\(episodeCell)") {
            return episodes.map { (title, $0) }
        }
        if let code = columns.code.flatMap({ row[safe: $0] }), let spans = EpisodePatterns.spans(in: code) {
            return spans.map { (title, $0) }
        }
        if let season { return [(title, .season(season))] }
        if let named = EpisodeTitle.read(title) { return [(named.show, named.span)] }
        let inTitle = EpisodePatterns.claims(in: title)
        return inTitle.isEmpty ? [(title, .unspecified)] : inTitle.map { ($0.title, $0.span) }
    }

    private static func normalized(_ name: String) -> String {
        name.lowercased().replacing(/[_.\-]/, with: " ").trimmingCharacters(in: .whitespaces)
    }

    private static func firstIndex(in header: [String], matching names: Names.Match) -> Int? {
        header.firstIndex(where: names.exact.contains) ?? header.firstIndex { name in
            names.containing.contains { name.contains($0) } && !names.excluding.contains { name.contains($0) }
        }
    }
}

/// The column names TV Box recognizes, in English, as trackers and spreadsheets usually write them.
private nonisolated enum Names {
    struct Match {
        let exact: Set<String>
        let containing: [String]
        let excluding: [String]
    }

    static let show = Match(exact: ["show", "series", "program", "programme", "tv show"], containing: ["show", "series"],
                            excluding: ["episode", "season", "id", "year", "date", "count"])
    static let title = Match(exact: ["title", "name"], containing: ["title", "name"], excluding: ["episode", "season", "user"])
    static let season = Match(exact: ["s", "season", "s no"], containing: ["season"], excluding: ["count", "name", "title"])
    static let episode = Match(exact: ["e", "ep", "episode", "ep no", "episode no"], containing: ["episode number", "episode no", "ep no"],
                               excluding: ["title", "name", "count"])
    static let date = Match(exact: ["date", "watched", "when", "day"], containing: ["date", "watched at", "watched on", "time"],
                            excluding: ["air", "release", "created", "premiere", "runtime", "times"])
    static let kind = Match(exact: ["type", "kind", "category", "media"], containing: ["title type", "media type"], excluding: [])
}

extension Array {
    /// The element at an index, or nil past the end, for rows shorter than their header.
    nonisolated subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
