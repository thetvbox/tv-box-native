import Foundation

/// Numbers and logger names of Show Detail.
public nonisolated enum ShowDetailConstants {
    public static let ratingStep = 0.5
    public static let maximumRating = 5.0
    /// How many recent seasons and episodes Catch Me Up reads, to stay within the on-device model's context.
    static let catchUpSeasons = 2
    static let catchUpEpisodes = 12
    static let subsystem = "com.thetvbox.ios"
    static let logCategory = "show-detail"
}
