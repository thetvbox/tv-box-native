import Foundation

/// The section heading members whose names don't start with a letter share, how much Compare reads and shows, and how long a report runs.
nonisolated enum SocialConstants {
    static let otherSection = "#"
    static let percent = 100
    static let comparedGenres = 6
    static let genreSample = 60
    /// The most a report's details hold, as the database allows.
    static let reportDetailsLimit = 1000
}
