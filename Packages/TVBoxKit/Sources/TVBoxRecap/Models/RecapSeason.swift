import Foundation
import TVBoxData

/// When people look back on a year: from December 1 through January 31, once most of it is watched and until its last days have been seen.
public nonisolated enum RecapSeason {
    private static let firstMonth = 12
    private static let lastMonth = 1

    /// The year being looked back on, which in January is still the one that just ended; nil for the rest of the year.
    public static func year(on date: Date, calendar: Calendar = .localGregorian) -> Int? {
        let year = calendar.component(.year, from: date)
        switch calendar.component(.month, from: date) {
        case firstMonth: return year
        case lastMonth: return year - 1
        default: return nil
        }
    }
}
