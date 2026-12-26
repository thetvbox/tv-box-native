import Foundation

/// One day of the list, with its notifications newest first.
public nonisolated struct NotificationDay: Identifiable, Equatable, Sendable {
    public let start: Date
    public let items: [AppNotification]

    public var id: Date { start }

    /// Splits notifications into days, newest day first.
    static func group(_ items: [AppNotification], calendar: Calendar) -> [NotificationDay] {
        Dictionary(grouping: items) { calendar.startOfDay(for: $0.createdAt) }
            .map { NotificationDay(start: $0, items: $1.sorted { $0.createdAt > $1.createdAt }) }
            .sorted { $0.start > $1.start }
    }
}
