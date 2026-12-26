import TVBoxData

/// What Apple Intelligence makes of a request: filters, the people it names spelled right, and shows it could be describing.
public nonisolated struct SearchGuess: Equatable, Sendable {
    public var terms: [SearchTerm]
    public var people: [String]
    public var shows: [String]

    public init(terms: [SearchTerm] = [], people: [String] = [], shows: [String] = []) {
        self.terms = terms
        self.people = people
        self.shows = shows
    }
}

/// Works out a request the app couldn't finish; Apple Intelligence in the app, given TMDB's genres so it can't invent one.
public protocol SearchInterpreter: Sendable {
    /// The well-known person a misspelled name stands for; nil when it can't tell.
    func person(misspelledAs name: String) async -> String?
    func guess(at words: String, genres: [TmdbGenre]) async -> SearchGuess
}
