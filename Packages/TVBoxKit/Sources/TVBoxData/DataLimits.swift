import Foundation

/// Fetch sizes shared by the repositories.
public nonisolated enum DataLimits {
    public static let postgrestMaxRowsPerRequest = 1_000
    public static let activityFetch = 20_000
    public static let groupActivityFetch = 500
    public static let groupWatchedFetch = 1_500
    public static let undoSeconds = 8
    public static let episodesPerDeleteRequest = 50
    public static let scatteredEpisodeListing = 4
    public static let firstValidDatePart = 1
}
