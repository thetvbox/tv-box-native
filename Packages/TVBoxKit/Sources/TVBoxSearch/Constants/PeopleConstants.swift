/// How people in a search are found and their shows weighed.
nonisolated enum PeopleConstants {
    /// The jobs that make a show someone's own, the most telling first.
    static let mainJobs = ["Creator", "Director", "Writer", "Executive Producer"]
    /// How someone found through a show they created is marked.
    static let maker = "Creator"
    static let selfWords = ["self", "himself", "herself", "themselves", "themself"]
    static let talkGenres: Set<Int> = [SearchVocabulary.Genre.talk, SearchVocabulary.Genre.news]
    /// This many episodes makes someone a regular rather than a guest.
    static let regularEpisodes = 10
    static let guestShare = 0.3
    /// Added to every show's votes, so one nobody has rated still counts for something.
    static let fewestVotes = 10
    /// How much an actor's work behind the camera counts beside their parts.
    static let sideWorkShare = 0.7
    static let nameLengths = 2 ... 4
    static let mostGuesses = 8
    static let shortestSurname = 5
    /// How alike a name typed and a real one must be to be the same person or show.
    static let sameName = 0.82
    static let shelfLimit = 10
    static let shortestShelfSearch = 3
    static let longestShelfSearch = 4
    static let mostCreators = 1
    static let factChecks = 40
}
