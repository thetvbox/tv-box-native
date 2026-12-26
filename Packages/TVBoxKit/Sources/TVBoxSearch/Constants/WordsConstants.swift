/// How shows are found for what a search was understood to ask.
nonisolated enum WordsConstants {
    /// Enough recommendations to fill a phone's screen without topping them up.
    static let enoughSimilar = 9
    static let votesWhenKnown = 200
    static let sharedGenres = 2
    static let mostKeywords = 20
    static let plural = "s"
    static let shortestPlural = 3
    /// Shorter words by themselves say too little to be what a show is about.
    static let shortestTheme = 4
    static let mostGuessedShows = 8
    /// This many themes at once is a story being told rather than a list of wishes.
    static let themesInAStory = 3
    /// Letting go of more than this leaves shows nobody asked for.
    static let mostLetGo = 2
    static let phraseWeight = 2.0
    static let mostNearest = 12
    /// How much of a misspelt word is searched for, since its start is usually right.
    static let trustedShare = 0.6
    /// Fewer words than this are a name, so Apple Intelligence isn't asked about them.
    static let fewestWordsToAsk = 2
    static let titleShelf = 10
    static let thinkingPauseMilliseconds = 450
}
