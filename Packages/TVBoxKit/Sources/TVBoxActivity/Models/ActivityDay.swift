import Foundation
import TVBoxData

/// One day of the feed, newest first; a nil day holds what happened at a time nobody remembers.
public nonisolated struct ActivityDay: Identifiable, Equatable, Sendable {
    public let day: Date?
    /// What each friend did that day, whoever did something last first.
    public let friends: [FriendDay]

    public var id: Date { day ?? .distantPast }

    public var items: [ActivityFeedItem] { friends.flatMap(\.items) }

    init(day: Date?, items: [ActivityFeedItem]) {
        self.day = day
        let byFriend = Dictionary(grouping: items, by: \.actorID)
        var seen = Set<UUID>()
        friends = items.map(\.actorID).filter { seen.insert($0).inserted }.map { friend in
            FriendDay(actorID: friend, day: day, items: byFriend[friend] ?? [])
        }
    }

    /// The items grouped by the day they happened, newest day first, with the undated ones last.
    static func group(_ items: [ActivityFeedItem], calendar: Calendar) -> [ActivityDay] {
        let grouped = Dictionary(grouping: items) { item in item.isUndated ? nil : calendar.startOfDay(for: item.at) }
        let days = grouped.compactMap { day, items in day.map { ActivityDay(day: $0, items: items) } }.sorted { $0.id > $1.id }
        guard let undated = grouped[nil] else { return days }
        return days + [ActivityDay(day: nil, items: undated)]
    }
}

/// Everything one friend did in a day, newest first, so a busy friend takes one card instead of the whole page.
public nonisolated struct FriendDay: Identifiable, Equatable, Sendable {
    public let actorID: UUID
    let day: Date?
    public let items: [ActivityFeedItem]

    public var id: String { "\(actorID.uuidString)-\((day ?? .distantPast).timeIntervalSinceReferenceDate)" }

    /// The first few things, or all of them when that would hide only one.
    public var highlights: ArraySlice<ActivityFeedItem> {
        items.count > ActivityConstants.dayHighlights + 1 ? items.prefix(ActivityConstants.dayHighlights) : items[...]
    }
}
