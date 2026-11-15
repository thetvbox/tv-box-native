import Foundation

public nonisolated extension Calendar {
    /// Gregorian in the member's time zone and language, so years and months count as the web counts them and end at local midnight.
    static var localGregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        calendar.locale = .autoupdatingCurrent
        return calendar
    }
}
