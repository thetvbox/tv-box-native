import Foundation

public extension Calendar {
    /// A Gregorian calendar in UTC, so day boundaries in tests don't depend on the machine's time zone.
    static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }
}
