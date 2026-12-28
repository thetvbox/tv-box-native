import Foundation

/// Decides which episodes have aired, preferring TVmaze's corrected dates over TMDB's.
public nonisolated enum AirDates {
    private static let dateFields: [Calendar.Component] = [.year, .month, .day]

    /// True when a `yyyy-MM-dd` date is after today on the viewer's calendar.
    public static func isFuture(_ dateString: String, now: Date = .now, calendar: Calendar = .current) -> Bool {
        isAfter(today(now, calendar: calendar), dateString)
    }

    /// Compares year, month, and day as numbers, since asking the calendar about every episode of a long season is slow.
    private static func isAfter(_ today: [Int], _ dateString: String) -> Bool {
        parts(of: dateString).map { today.lexicographicallyPrecedes($0) } ?? false
    }

    private static func today(_ now: Date, calendar: Calendar) -> [Int] {
        let gregorian = gregorian(like: calendar)
        return dateFields.map { gregorian.component($0, from: now) }
    }

    /// The calendar TMDB writes its dates in, in the viewer's time zone.
    private static func gregorian(like calendar: Calendar) -> Calendar {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }

    private static func parts(of dateString: String) -> [Int]? {
        let parts = dateString.split(separator: "-").compactMap { Int($0) }
        return parts.count == dateFields.count && parts.allSatisfy { $0 >= DataLimits.firstValidDatePart } ? parts : nil
    }

    /// The start of a `yyyy-MM-dd` day on the viewer's calendar, or nil when the text isn't a date.
    public static func day(_ dateString: String, calendar: Calendar = .current) -> Date? {
        parts(of: dateString).flatMap { gregorian(like: calendar).date(from: components(for: $0)) }
    }

    /// The `yyyy-MM-dd` day a moment falls on where the member is.
    static func text(_ moment: Date, calendar: Calendar) -> String {
        gregorian(like: calendar).startOfDay(for: moment).formatted(dayStyle(calendar.timeZone))
    }

    /// How many days after one `yyyy-MM-dd` day another is.
    static func days(from first: String, to second: String) -> Int? {
        guard let start = day(first, calendar: utc), let end = day(second, calendar: utc) else { return nil }
        return utc.dateComponents([.day], from: start, to: end).day
    }

    /// The `yyyy-MM-dd` day some days after another.
    static func moved(_ dateString: String, by days: Int) -> String? {
        day(dateString, calendar: utc)
            .flatMap { utc.date(byAdding: .day, value: days, to: $0) }
            .map { text($0, calendar: utc) }
    }

    private static func dayStyle(_ timeZone: TimeZone) -> Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
    }

    /// Counts days without a clock change ever making one short.
    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// The year a `yyyy-MM-dd` day is in, or nil when there's no date.
    public static func year(of dateString: String?) -> Int? {
        dateString.flatMap { Int($0.prefix(DataLimits.yearDigits)) }
    }

    private static func components(for parts: [Int]) -> DateComponents {
        var components = DateComponents()
        for (field, value) in zip(dateFields, parts) { components.setValue(value, for: field) }
        return components
    }

    /// The corrected air date for an episode if there is one, else TMDB's own.
    public static func effective(for episode: TmdbEpisode, corrected: [EpisodeKey: String]) -> String? {
        guard let tmdbDate = episode.airDate else { return nil }
        return corrected[episode.key] ?? tmdbDate
    }
}
