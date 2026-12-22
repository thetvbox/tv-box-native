import Foundation
import TVBoxData

/// What a search in plain words came to: each thing understood, and the shows that fit them all.
public nonisolated struct UnderstoodSearch: Equatable, Sendable {
    public internal(set) var terms: [SearchTerm]
    public internal(set) var shows: [TmdbShowSummary]
    /// Words that couldn't be placed, so the page can say they were left out.
    public let unplaced: [String]
    /// Whether Apple Intelligence worked out some of it.
    public let usedIntelligence: Bool
    /// Whether movies were asked for, so the page can say these are shows.
    public let asksForFilms: Bool
}

/// Works out a request the vocabulary couldn't finish; Apple Intelligence in the app, given TMDB's genres so it can't invent one.
public protocol SearchInterpreter: Sendable {
    func terms(for words: String, genres: [TmdbGenre]) async -> [SearchTerm]
}
