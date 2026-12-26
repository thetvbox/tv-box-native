/// How Picks for You are gathered, scored, and varied.
nonisolated enum PicksConstants {
    static let picks = 12
    /// How many of the best are compared for variety.
    static let longList = 60
    static let signals = 24
    static let seeds = 8
    static let topGenres = 3
    /// How many genres can be tuned before asking to see them all.
    static let mainGenres = 5
    /// How full the favorite genre's bar is, leaving room above it for one that's asked for.
    static let mostUntuned = 0.7
    /// How many of a service's newest arrivals are looked at.
    static let arrivals = 5
    /// Charted shows are small and mostly kept from the day before, so more are read at once than usual.
    static let chartReads = 12

    // How much each show says about taste.
    static let half = 0.5
    static let halfLifeDays = 120.0
    static let oldestCounts = 0.15
    static let fullyWatched = 6.0
    static let middleRating = 2.5
    static let droppedWeight = -0.6
    static let askedWeight = 1.5
    static let dramaShare = 0.6
    static let likedGenre = 0.3

    // How much each part of a score counts.
    static let tasteCounts = 1.2
    static let bestGenreShare = 0.7
    static let kinshipCounts = 0.8
    static let placeDrop = 0.15
    static let chartDrop = 0.05
    static let extraChart = 0.1
    static let trendingTop = 0.85
    static let trendingDrop = 0.02
    static let arrivingHeat = 0.5
    static let newBonus = 0.3
    static let unfamiliarLanguage = 0.6
    /// More than the favorite genre and a place at the top of the charts together, so asking for a genre changes the first pick.
    static let tunedGenre = 2.25
    static let sameLink = 0.3
    static let sameGenre = 0.12
    static let sameService = 0.08

    static let newDays = 365.0
    static let currentDays = 900.0
    static let yearsBack = 2
    /// Kinds of show suggested only to people who watch them.
    static let nicheGenres: Set<Int> = [
        SearchVocabulary.Genre.news, SearchVocabulary.Genre.talk, SearchVocabulary.Genre.soap, SearchVocabulary.Genre.kids,
        SearchVocabulary.Genre.reality
    ]
}
