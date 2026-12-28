import Foundation

extension TmdbShowDetail {
    /// The seasons with an episode about to air or just out, by TMDB's dates, which can be days off and move on before the day is over.
    public nonisolated func airingSeasons(now: Date = .now, calendar: Calendar = .current) -> Set<Int> {
        let recently = calendar.date(byAdding: .day, value: -DataLimits.newEpisodeWindowDays, to: calendar.startOfDay(for: now)) ?? now
        let last = lastAiring.flatMap { airing in
            airing.airDate.flatMap { AirDates.day($0, calendar: calendar) }.flatMap { $0 >= recently ? airing : nil }
        }
        let next = nextAiring.flatMap { $0.airDate == nil ? nil : $0 }
        return Set([last, next].compactMap { $0?.seasonNumber }).subtracting([DataLimits.specialsSeason])
    }
}
