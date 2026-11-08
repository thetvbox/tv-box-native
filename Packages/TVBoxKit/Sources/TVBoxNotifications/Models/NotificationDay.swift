import Foundation

/// One section of the list: today, yesterday, or an earlier day, with its notifications newest first.
public nonisolated struct NotificationDay: Identifiable, Equatable, Sendable {
    public enum Label: Equatable, Sendable {
        case today
        case yesterday
        case date(Date)
    }

    let start: Date
    public let label: Label
    public let items: [AppNotification]

    public var id: Date { start }

    /// Splits notifications into days, newest day first.
    static func group(_ items: [AppNotification], calendar: Calendar, now: Date) -> [NotificationDay] {
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: NotificationsConstants.previousDay, to: today)
        let byDay = Dictionary(grouping: items) { calendar.startOfDay(for: $0.createdAt) }
        return byDay.keys.sorted(by: >).map { start in
            let label: Label = start == today ? .today : start == yesterday ? .yesterday : .date(start)
            let newestFirst = byDay[start, default: []].sorted { $0.createdAt > $1.createdAt }
            return NotificationDay(start: start, label: label, items: newestFirst)
        }
    }
}
