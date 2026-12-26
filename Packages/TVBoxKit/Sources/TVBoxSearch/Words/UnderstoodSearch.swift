import TVBoxData

/// What a search in plain words came to: each thing understood, and the shows that fit them all.
public nonisolated struct UnderstoodSearch: Equatable, Sendable {
    public internal(set) var terms: [SearchTerm]
    public internal(set) var shows: [TmdbShowSummary]
    /// What the person named did on each show, by the show's id.
    public internal(set) var roles: [Int: ShowRole] = [:]
    /// What was let go to find anything, so the page can say these are only close.
    public internal(set) var letGo: [SearchTerm] = []
    /// Whether the shows only share some of what was asked, as when a story was told.
    public internal(set) var isNearest = false
    /// Shows a description could mean, from Apple Intelligence and checked on TMDB.
    public internal(set) var guesses: [TmdbShowSummary] = []
    /// Words that couldn't be placed, so the page can say they were left out.
    public let unplaced: [String]
    /// Whether Apple Intelligence worked out some of it.
    public let usedIntelligence: Bool
    /// Whether movies were asked for, so the page can say these are shows.
    public let asksForFilms: Bool

    /// What the shows found really go by, each a chip that can be taken off.
    public var usedTerms: [SearchTerm] { terms.filter { !letGo.contains($0) } }

    /// The people named, to show who they are over their shows.
    public var people: [TmdbPerson] {
        terms.compactMap { if case let .person(person) = $0 { person } else { nil } }
    }
}
