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

    /// The first episode that has not aired yet, judged by effective air dates.
    public static func nextUpcoming(
        in episodes: [TmdbEpisode],
        corrected: [EpisodeKey: String],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> TmdbEpisode? {
        let today = today(now, calendar: calendar)
        return episodes.first { episode in
            effective(for: episode, corrected: corrected).map { isAfter(today, $0) } ?? false
        }
    }
}
