import Foundation
import FoundationModels
import TVBoxImport

/// Apple Intelligence's on-device model reading what the rules can't; every answer is checked against the text and TMDB.
@available(iOS 26, *)
struct IntelligenceInterpreter: HistoryInterpreter {
    /// The interpreter when this device has Apple Intelligence turned on and ready, else nil so the rules read alone.
    static var available: (any HistoryInterpreter)? {
        SystemLanguageModel.default.availability == .available ? IntelligenceInterpreter() : nil
    }

    func columns(of rows: [[String]]) async -> ColumnMap? {
        let table = rows.enumerated().map { "Row \($0.offset): " + $0.element.enumerated().map { "[\($0.offset)] \($0.element)" }
            .joined(separator: " | ") }.joined(separator: "\n")
        let session = LanguageModelSession(instructions: Instructions(ImportPrompts.columns))
        guard let guess = try? await session.respond(to: table, generating: ColumnGuess.self).content,
              guess.showColumn >= 0 else { return nil }
        return ColumnMap(
            show: guess.showColumn, season: guess.seasonColumn.nonNegative, episode: guess.episodeColumn.nonNegative,
            code: guess.codeColumn.nonNegative, date: guess.dateColumn.nonNegative, hasHeader: guess.firstRowNamesColumns
        )
    }

    func claims(in text: String) async -> [WatchClaim] {
        let session = LanguageModelSession(instructions: Instructions(ImportPrompts.watches))
        guard let read = try? await session.respond(to: text, generating: WatchList.self).content else {
            return []
        }
        return read.watches.compactMap(\.claim)
    }
}

/// Apple Intelligence for the import when this device has it ready; iOS 18 and devices without it read with the rules alone.
enum ImportIntelligence {
    static var interpreter: (any HistoryInterpreter)? {
        if #available(iOS 26, *) { return IntelligenceInterpreter.available }
        return nil
    }
}

/// Which column holds what, as the model judges it; -1 for a column the table doesn't have.
@available(iOS 26, *)
@Generable
private struct ColumnGuess {
    @Guide(description: "Index of the column holding the TV show's name, or -1 if none")
    var showColumn: Int
    @Guide(description: "Index of the column holding the season number, or -1 if none")
    var seasonColumn: Int
    @Guide(description: "Index of the column holding the episode number, or -1 if none")
    var episodeColumn: Int
    @Guide(description: "Index of a column holding codes like S01E02 or 1x02, or -1 if none")
    var codeColumn: Int
    @Guide(description: "Index of the column holding when it was watched, or -1 if none")
    var dateColumn: Int
    @Guide(description: "True when row 0 holds column names rather than a watched show")
    var firstRowNamesColumns: Bool
}

/// Every watch the text mentions.
@available(iOS 26, *)
@Generable
private struct WatchList {
    @Guide(description: "Every TV show the text says was watched, one entry per show and season or episode run")
    var watches: [ReadWatch]
}

/// One watch as the model reads it; 0 and empty text stand for what the text doesn't say.
@available(iOS 26, *)
@Generable
private struct ReadWatch {
    @Guide(description: "The TV show's name exactly as written in the text, without season or episode")
    var show: String
    @Guide(description: "The season number, or 0 when the text doesn't give one")
    var season: Int
    @Guide(description: "The first episode number watched, or 0 when the whole season or show is meant or none is given")
    var firstEpisode: Int
    @Guide(description: "The last episode number watched in this run, the same as firstEpisode for one episode, or 0")
    var lastEpisode: Int
    @Guide(description: "True only when the text says the whole show was watched, finished, or completed")
    var wholeShow: Bool
    @Guide(description: "When it was watched, copied exactly from the text, or empty when the text doesn't say")
    var watchedOn: String

    var claim: WatchClaim? {
        let title = show.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }
        let date = watchedOn.isEmpty ? nil : DateText.parse(watchedOn)
        return WatchClaim(title: title, span: span, watchedAt: date)
    }

    private var span: WatchClaim.Span {
        if season > 0, firstEpisode > 0 { return .episodes(season: season, first: firstEpisode, last: max(firstEpisode, lastEpisode)) }
        if season > 0 { return .season(season) }
        if firstEpisode > 0 { return .episodes(season: 1, first: firstEpisode, last: max(firstEpisode, lastEpisode)) }
        return wholeShow ? .show : .unspecified
    }
}

/// What the model is told; short, since every word takes room from the text it reads.
@available(iOS 26, *)
private enum ImportPrompts {
    static let columns = """
        You read a table exported from a TV tracking app or spreadsheet. Say which column holds each kind of value. \
        Use -1 for any kind the table doesn't have.
        """
    static let watches = """
        You read notes, lists, or screenshot text about TV a person watched. List each TV show the text says they watched, \
        with its season and episodes when given. A season heading followed by a list of episodes is one run. \
        Ignore movies, ads, app buttons, menus, and anything that isn't a TV show they watched. Never invent shows.
        """
}

private extension Int {
    var nonNegative: Int? {
        self >= 0 ? self : nil
    }
}
