import Foundation
import TVBoxData

/// Turns the episodes to come into at most one alert a day, at the member's time.
nonisolated struct EpisodeAlertPlan {
    /// Minutes after midnight that alerts arrive.
    let minutes: Int
    let now: Date
    let calendar: Calendar

    /// One alert for each day something airs, soonest first; a day whose time has passed gets none.
    func alerts(for airings: [AiringEpisode]) -> [EpisodeAlert] {
        let days = Dictionary(grouping: airings) { calendar.startOfDay(for: $0.day) }
        let last = calendar.date(byAdding: .day, value: NotificationsConstants.Alerts.daysAhead, to: now) ?? now
        return days.keys.sorted().compactMap { day in
            let fires = time(on: day)
            guard day < last, let date = calendar.date(from: fires), date > now else { return nil }
            return alert(for: days[day] ?? [], fires: fires)
        }
    }

    /// The one nudge for someone with no show yet, or nil once its time has passed.
    func firstShow(on date: Date) -> EpisodeAlert? {
        guard date > now else { return nil }
        return EpisodeAlert(
            id: NotificationsConstants.Alerts.firstShowID,
            title: String(localized: "What Are You Watching?", bundle: .module),
            body: String(localized: "Add a show, and TV Box tells you when a new episode is out.", bundle: .module),
            fires: gregorian.dateComponents([.year, .month, .day, .hour, .minute], from: date),
            show: nil,
            kind: NotificationsConstants.Payload.firstShow
        )
    }

    /// When that nudge arrives: at the member's time, two days from now.
    var firstShowDate: Date {
        let day = calendar.date(byAdding: .day, value: NotificationsConstants.Alerts.daysBeforeFirstShow, to: now) ?? now
        return calendar.date(from: time(on: day)) ?? day
    }

    private func time(on day: Date) -> DateComponents {
        var components = gregorian.dateComponents([.year, .month, .day], from: day)
        components.hour = minutes / NotificationsConstants.Alerts.minutesPerHour
        components.minute = minutes % NotificationsConstants.Alerts.minutesPerHour
        return components
    }

    /// iOS reads the alert's date in this calendar, whichever one the phone shows.
    private var gregorian: Calendar {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }

    private func alert(for episodes: [AiringEpisode], fires: DateComponents) -> EpisodeAlert {
        let shows = episodes.map(\.show).uniqued()
        let only = shows.count == 1 ? shows.first : nil
        let day = [fires.year, fires.month, fires.day].map { String($0 ?? 0) }.joined(separator: "-")
        return EpisodeAlert(
            id: NotificationsConstants.Alerts.idPrefix + day,
            title: only?.name ?? String(localized: "New Episodes Today", bundle: .module),
            body: only == nil ? names(of: shows) : news(of: episodes),
            fires: fires,
            show: only,
            kind: NotificationsConstants.Payload.newEpisode
        )
    }

    /// What's out of one show, never by an episode's name, which can give something away.
    private func news(of episodes: [AiringEpisode]) -> String {
        guard let first = episodes.min(by: { ($0.season, $0.number) < ($1.season, $1.number) }) else { return "" }
        if first.number == 1 { return String(localized: "Season \(first.season) starts today.", bundle: .module) }
        guard episodes.count > 1 else {
            return String(localized: "Season \(first.season), Episode \(first.number) comes out today.", bundle: .module)
        }
        return String(localized: "\(episodes.count) new episodes come out today.", bundle: .module)
    }

    private func names(of shows: [ShowRef]) -> String {
        let named = shows.prefix(NotificationsConstants.Alerts.showsNamed).map(\.name)
        let others = shows.count - named.count
        let more = others > 0 ? [String(localized: "\(others) more", bundle: .module)] : []
        return (named + more).formatted(.list(type: .and))
    }
}

private nonisolated extension [ShowRef] {
    /// Each show once, in the order they come.
    func uniqued() -> [ShowRef] {
        var seen = Set<Int>()
        return filter { seen.insert($0.id).inserted }
    }
}
