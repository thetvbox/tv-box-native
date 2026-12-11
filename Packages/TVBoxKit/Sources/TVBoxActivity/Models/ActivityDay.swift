import Foundation
import TVBoxData

/// One day of the feed, newest first; a nil day holds what happened at a time nobody remembers.
public nonisolated struct ActivityDay: Identifiable, Equatable, Sendable {
    public let day: Date?
    public let items: [ActivityFeedItem]
    /// The day's items as the feed shows them, with each person's run of finishes or ratings folded into one line.
    public let entries: [ActivityEntry]

    public var id: Date { day ?? .distantPast }

    init(day: Date?, items: [ActivityFeedItem]) {
        self.day = day
        self.items = items
        entries = ActivityEntry.collapse(items)
    }

    /// The items grouped by the day they happened, newest day first, with the undated ones last.
    static func group(_ items: [ActivityFeedItem], calendar: Calendar) -> [ActivityDay] {
        let grouped = Dictionary(grouping: items) { item in item.isUndated ? nil : calendar.startOfDay(for: item.at) }
        let days = grouped.compactMap { day, items in day.map { ActivityDay(day: $0, items: items) } }.sorted { $0.id > $1.id }
        guard let undated = grouped[nil] else { return days }
        return days + [ActivityDay(day: nil, items: undated)]
    }
}

/// Someone the feed can be narrowed to, and how many of the feed's items and watching tiles are theirs.
public nonisolated struct ActivityPerson: Identifiable, Equatable, Sendable {
    public let member: Member
    public let count: Int

    public var id: UUID { member.id }
}

/// A genre the Now Watching shelf can be narrowed to, and how many of its shows have it.
public nonisolated struct ActivityGenre: Identifiable, Equatable, Sendable {
    public let genre: TmdbGenre
    public let count: Int

    public var id: Int { genre.id }
}

public nonisolated extension ActivityFeedItem {
    /// The member who did it: who rated or finished the show, or who followed someone.
    var actorID: UUID {
        switch self {
        case .show(let event): event.userID
        case .follow(let event): event.followerID
        }
    }

    /// Finished on a day nobody remembers.
    var isUndated: Bool {
        if case .show(let event) = self { return event.atUnknown }
        return false
    }
}
