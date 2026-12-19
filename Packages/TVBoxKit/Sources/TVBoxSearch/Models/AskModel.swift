import Foundation
import Observation
import TVBoxData

/// What a search in plain words came to: TMDB's filters, and a show it should be like when one was named.
public nonisolated struct AskedSearch: Equatable, Sendable {
    public var query: ShowQuery
    /// A show named as the model, as in "something like Shōgun".
    public var like: String?

    public init(query: ShowQuery, like: String? = nil) {
        self.query = query
        self.like = like
    }
}

/// Turns plain words into filters; Apple Intelligence in the app, given TMDB's genres to pick from so it can't invent one.
public protocol SearchInterpreter: Sendable {
    func search(for words: String, genres: [TmdbGenre]) async -> AskedSearch?
}

/// Ask Search: "short British mysteries" becomes TMDB's own filters and shows, each filter a chip saying what was understood.
@MainActor
@Observable
public final class AskModel {
    public enum Phase: Equatable {
        case idle
        case asking(String)
        /// What was asked, what was understood, and the shows.
        case answered(words: String, understood: [String], shows: [TmdbShowSummary])
        /// The words couldn't be turned into a search.
        case notUnderstood(String)
    }

    public private(set) var phase: Phase = .idle
    @ObservationIgnored private let tmdb: any TmdbService
    @ObservationIgnored private let interpreter: any SearchInterpreter

    public init(services: SearchServices, interpreter: any SearchInterpreter) {
        tmdb = services.tmdb
        self.interpreter = interpreter
    }

    /// Whether words read like a request rather than a title: a few words at least.
    public static func isQuestion(_ words: String) -> Bool {
        words.split(whereSeparator: \.isWhitespace).count >= AskConstants.fewestWords
    }

    public func ask(_ words: String) async {
        phase = .asking(words)
        let genres = (try? await tmdb.tvGenres()) ?? []
        guard let asked = await interpreter.search(for: words, genres: genres) else {
            phase = .notUnderstood(words)
            return
        }
        let shows = await shows(for: asked)
        phase = .answered(words: words, understood: Self.chips(for: asked, genres: genres), shows: shows)
    }

    /// TMDB's recommendations from the named show, narrowed by any genres, or else discover with the filters.
    private func shows(for asked: AskedSearch) async -> [TmdbShowSummary] {
        if let like = asked.like, let model = try? await tmdb.searchShows(query: like).first {
            let similar = (try? await tmdb.recommendations(showID: model.id)) ?? []
            let genres = Set(asked.query.genreIDs)
            return similar.filter { genres.isSubset(of: Set($0.genreIDs ?? [])) }
        }
        return (try? await tmdb.discoverShows(matching: asked.query)) ?? []
    }

    /// What was understood, in words: "Mystery", "From the UK", "In Korean", "2010–2019", "Episodes under 45 min", "Ended".
    static func chips(for asked: AskedSearch, genres: [TmdbGenre]) -> [String] {
        let query = asked.query
        var chips = asked.like.map { [String(localized: "Like \($0)", bundle: .module)] } ?? []
        chips += query.genreIDs.compactMap { id in genres.first { $0.id == id }?.name }
        if let country = query.originCountry, let name = Locale.current.localizedString(forRegionCode: country) {
            chips.append(String(localized: "From \(name)", bundle: .module))
        }
        if let language = query.originalLanguage, let name = Locale.current.localizedString(forLanguageCode: language) {
            chips.append(String(localized: "In \(name)", bundle: .module))
        }
        switch (query.firstYear, query.lastYear) {
        case let (first?, last?): chips.append("\(String(first))–\(String(last))")
        case let (first?, nil): chips.append(String(localized: "Since \(String(first))", bundle: .module))
        case let (nil, last?): chips.append(String(localized: "Before \(String(last + 1))", bundle: .module))
        case (nil, nil): break
        }
        if let minutes = query.longestEpisode { chips.append(String(localized: "Episodes under \(minutes) min", bundle: .module)) }
        if query.endedOnly { chips.append(String(localized: "Ended", bundle: .module)) }
        if let score = query.minimumScore {
            chips.append(String(localized: "Rated \(score, format: .number.precision(.fractionLength(1)))+", bundle: .module))
        }
        return chips
    }
}

nonisolated enum AskConstants {
    /// "short British mysteries" is a question; "the bear" is a title.
    static let fewestWords = 3
}
