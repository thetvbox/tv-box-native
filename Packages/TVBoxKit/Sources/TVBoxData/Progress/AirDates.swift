import Foundation

/// Decides which episodes have aired, preferring TVmaze's corrected dates over TMDB's.
public nonisolated enum AirDates {
    private static let dateFields: [Calendar.Component] = [.year, .month, .day]

    /// True when a `yyyy-MM-dd` date is after today on the viewer's calendar.
    public static func isFuture(_ dateString: String, now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard let target = day(dateString, calendar: calendar) else { return false }
        return target > calendar.startOfDay(for: now)
    }

    /// The start of a `yyyy-MM-dd` day on the viewer's calendar, or nil when the text isn't a date.
    public static func day(_ dateString: String, calendar: Calendar = .current) -> Date? {
        let parts = dateString.split(separator: "-").compactMap { Int($0) }
        guard parts.count == dateFields.count, parts.allSatisfy({ $0 >= DataLimits.firstValidDatePart }) else { return nil }
        return calendar.date(from: components(for: parts))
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
        episodes.first { episode in
            effective(for: episode, corrected: corrected).map { isFuture($0, now: now, calendar: calendar) } ?? false
        }
    }
}
