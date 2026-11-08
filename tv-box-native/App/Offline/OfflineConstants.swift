import Foundation

/// Names and fixed answers of the offline data UI tests run against.
nonisolated enum OfflineConstants {
    static let catalogName = "OfflineCatalog"
    static let catalogExtension = "json"
    static let imdbRating = 8.7
    static let rottenTomatoesScore = 97
    static let region = "US"
    static let groupUsername = "ada"
    static let darkAppearanceArgument = "-uitest-dark-appearance"

    /// The shows the `watching` scenario starts partway through or saving for later.
    enum Watching {
        static let bear = 136_315
        static let shogun = 126_308
        static let severance = 95_396
        static let slowHorses = 95_480
        static let andor = 83_867
        static let bearEpisodesWatched = 3
        static let bearTotalEpisodes = 8
        static let shogunTotalEpisodes = 10
        static let severanceSeasonOneEpisodes = 9
        static let severanceSecondSeason = 2
        static let severanceSeasonTwoAired = 9
        static let severanceTotalEpisodes = 19
        static let bearDaysAgo = 1
        static let shogunDaysAgo = 3
        static let severanceDaysAgo = 5
        static let watchlistDaysAgo = 7
        static let secondsPerDay: TimeInterval = 86_400
    }
}
