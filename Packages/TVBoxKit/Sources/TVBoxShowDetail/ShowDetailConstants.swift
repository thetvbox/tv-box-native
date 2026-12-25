import Foundation

/// Numbers and logger names of Show Detail.
public nonisolated enum ShowDetailConstants {
    public static let ratingStep = 0.5
    public static let maximumRating = 5.0
    /// How many recent seasons and episodes Catch Me Up reads, to stay within the on-device model's context.
    static let catchUpSeasons = 2
    static let catchUpEpisodes = 12
    /// How many services the picker leads with: two rows on a phone.
    static let popularChoices = 8
    static let imdbTitleURL = URL(string: "https://www.imdb.com/title/")
    static let imdbSearchURL = URL(string: "https://www.imdb.com/find")
    static let imdbQuery = "q"
    static let rottenTomatoesSearchURL = URL(string: "https://www.rottentomatoes.com/search")
    static let rottenTomatoesQuery = "search"
    static let subsystem = "com.thetvbox.ios"
    static let logCategory = "show-detail"
}
