import Foundation

/// Why a chosen file can't be imported.
public nonisolated enum ImportError: Error, Equatable, Sendable {
    /// Neither a TV Time tracking table nor a Trakt history.
    case unrecognizedFile
    /// The right kind of file, but no episodes in it.
    case noEpisodes

    /// What to tell the member, with what to do next.
    public var message: String {
        switch self {
        case .unrecognizedFile: String(localized: "That file isn't a TV Time or Trakt export. Choose another.", bundle: .module)
        case .noEpisodes: String(localized: "That file has no episodes TV Box can find on TMDB. Choose another.", bundle: .module)
        }
    }
}

/// Works out which tracker a file came from by what's inside it, then reads its watched episodes.
public nonisolated enum HistoryFile {
    public static func read(_ data: Data) throws(ImportError) -> ImportedHistory {
        let history = try parse(data)
        guard history.episodeCount > 0 else { throw .noEpisodes }
        return history
    }

    private static func parse(_ data: Data) throws(ImportError) -> ImportedHistory {
        guard let text = String(data: data, encoding: .utf8) else { throw .unrecognizedFile }
        if let first = text.first(where: { !$0.isWhitespace }), ImportConstants.openingBrackets.contains(first) {
            guard let watches = try? TraktHistory.episodes(in: data) else { throw .unrecognizedFile }
            return ImportedHistory(source: .trakt, watches: watches)
        }
        let table = CSVTable(text: text)
        guard TVTimeHistory.matches(table) else { throw .unrecognizedFile }
        return ImportedHistory(source: .tvTime, watches: TVTimeHistory.episodes(in: table))
    }
}
