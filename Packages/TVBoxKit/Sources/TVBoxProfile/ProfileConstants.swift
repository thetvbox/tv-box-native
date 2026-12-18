import Foundation

/// How Profile groups first-air dates into decades, counts days of watching, and how long a profile it has read counts as current.
nonisolated enum ProfileConstants {
    static let decadeLength = 10
    static let yearLength = 4
    /// A profile opened again after this long shows what it has at once and reads itself again behind the scenes.
    static let staleAfterSeconds: TimeInterval = 60
    static let hoursPerDay = 24
    /// Watch Time counts days only from this many, so a short stretch reads in hours alone.
    static let fewestDaysShown = 2
}
