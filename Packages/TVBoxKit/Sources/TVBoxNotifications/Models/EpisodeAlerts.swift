import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// New-episode alerts, set on this phone from the air dates it already has, so nothing about them reaches the server.
@MainActor
@Observable
public final class EpisodeAlerts {
    public private(set) var isOn: Bool
    /// Minutes after midnight that alerts arrive.
    public private(set) var minutes: Int

    @ObservationIgnored private let center: any AlertCenter
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let newest = NewestRun()

    public init(
        center: any AlertCenter,
        defaults: UserDefaults = .standard,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.center = center
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        isOn = defaults.object(forKey: NotificationsConstants.Alerts.isOnKey) as? Bool ?? true
        minutes = defaults.object(forKey: NotificationsConstants.Alerts.minutesKey) as? Int ?? NotificationsConstants.Alerts.usualMinutes
    }

    /// The alerts' time as a moment today, for the system's time picker.
    public var time: Date {
        let midnight = calendar.startOfDay(for: now())
        let hour = minutes / NotificationsConstants.Alerts.minutesPerHour
        let minute = minutes % NotificationsConstants.Alerts.minutesPerHour
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: midnight) ?? midnight
    }

    public func setOn(_ on: Bool) {
        isOn = on
        defaults.set(on, forKey: NotificationsConstants.Alerts.isOnKey)
    }

    public func setTime(_ time: Date) {
        let parts = calendar.dateComponents([.hour, .minute], from: time)
        minutes = (parts.hour ?? 0) * NotificationsConstants.Alerts.minutesPerHour + (parts.minute ?? 0)
        defaults.set(minutes, forKey: NotificationsConstants.Alerts.minutesKey)
    }

    /// Sets an alert for each day something airs, and takes back those that no longer hold.
    public func replan(for airings: [AiringEpisode]) async {
        await set(isOn ? plan.alerts(for: airings) : [])
    }

    /// For a member with no show yet: one nudge two days on, and never another.
    public func nudgeToFirstShow(userID: UUID) async {
        guard isOn else { return await set([]) }
        let key = NotificationsConstants.Alerts.firstShowKeyPrefix + userID.uuidString
        let date = defaults.object(forKey: key) as? Date ?? plan.firstShowDate
        defaults.set(date, forKey: key)
        await set([plan.firstShow(on: date)].compactMap(\.self))
    }

    /// Takes every alert back, since they're about the shows of whoever is leaving.
    public func signedOut() async {
        await newest.run { [center] in await center.removeAll() }
    }

    private var plan: EpisodeAlertPlan {
        EpisodeAlertPlan(minutes: minutes, now: now(), calendar: calendar)
    }

    /// Changes only what differs from what's waiting, so opening the app doesn't set everything again.
    private func set(_ alerts: [EpisodeAlert]) async {
        await newest.run { [center] in
            let waiting = await center.waiting()
            let wanted = Set(alerts.map(\.id))
            await center.remove(waiting.keys.filter { !wanted.contains($0) })
            let changed = alerts.filter { ![$0.fingerprint, $0.posterFingerprint].contains(waiting[$0.id]) }
            for alert in changed where !Task.isCancelled { await center.schedule(alert) }
            let plain = alerts.prefix(NotificationsConstants.Alerts.posters)
                .filter { $0.show?.posterPath != nil && waiting[$0.id] != $0.posterFingerprint }
            for alert in plain where !Task.isCancelled { await center.addPoster(to: alert) }
        }
    }
}
