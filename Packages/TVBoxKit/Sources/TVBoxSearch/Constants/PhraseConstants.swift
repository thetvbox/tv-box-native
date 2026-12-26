/// The words and numbers a search in plain words is read by.
nonisolated enum PhraseConstants {
    static let longestPhrase = 4
    static let onWord = "on"
    static let bestScore = 8.0
    static let lastClassicYear = 1_999
    static let earliestYear = 1_940
    static let yearsInDecade = 10
    /// "90s" is three characters; "1990s" says its century itself.
    static let shortDecadeLength = 3
    static let thisCentury = 2_000
    static let yearsInCentury = 100
    static let pair = 2
    static let shortestTypo = 5
    static let shortestStart = 2
    /// Known words too close to other everyday ones to guess at, as "night" is to "light".
    static let neverMeant: Set<String> = ["light", "happy", "chill"]
    static let likeWord = "like"
    static let similarWords = ["similar", "to"]
    /// Words that end the name of a show after "like".
    static let endsLike: Set<String> = ["but", "except", "without", "only", "on"]
    static let makerWords: Set<String> = [
        "creator", "creators", "maker", "makers", "writer", "writers", "people", "team", "showrunner", "director", "directors"
    ]
    static let afterMaker: Set<String> = ["of", "behind"]
    static let sinceWords: Set<String> = ["since", "after"]
    static let beforeWords: Set<String> = ["before", "until"]
    static let minuteWords: Set<String> = ["minute", "minutes", "min", "mins"]
    static let firstNamedDecade = 1_950
    static let decadeNames = ["fifties", "sixties", "seventies", "eighties", "nineties"]
}
