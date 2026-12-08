import Foundation
import TVBoxData

/// One line of the feed: one thing someone did, or a run of the same thing they did one after another, read together.
public nonisolated enum ActivityEntry: Identifiable, Equatable, Sendable {
    case single(ActivityFeedItem)
    /// Several shows one person finished, or rated, in a row, like "Grace rated 12 shows".
    case burst(ActivityBurst)

    public var id: String {
        switch self {
        case .single(let item): item.id
        case .burst(let burst): burst.id
        }
    }

    /// The items in the order given, newest first, each person's run of at least `ActivityConstants.burstMinimum`
    /// finishes or show ratings folded into one burst; a season rating or a follow always stands alone.
    static func collapse(_ items: [ActivityFeedItem]) -> [ActivityEntry] {
        var entries: [ActivityEntry] = []
        var run: [GroupActivityEvent] = []
        func close() {
            if run.count >= ActivityConstants.burstMinimum {
                entries.append(.burst(ActivityBurst(events: run)))
            } else {
                entries.append(contentsOf: run.map { .single(.show($0)) })
            }
            run = []
        }
        for item in items {
            guard case .show(let event) = item, event.seasonNumber == nil else {
                close()
                entries.append(.single(item))
                continue
            }
            if let last = run.last, last.userID != event.userID || last.finished != event.finished { close() }
            run.append(event)
        }
        close()
        return entries
    }
}

/// Shows one person finished, or rated, one after another, newest first; never fewer than `ActivityConstants.burstMinimum`.
public nonisolated struct ActivityBurst: Identifiable, Equatable, Sendable {
    public let events: [GroupActivityEvent]

    public var id: String { ActivityConstants.burstIDPrefix + (events.first?.id ?? "") }

    /// Who did them all.
    public var actorID: UUID? { events.first?.userID }

    /// True for a run of finishes, false for a run of ratings.
    public var finished: Bool { events.first?.finished ?? false }

    /// When the newest of them happened.
    public var at: Date? { events.first?.at }

    /// The ratings among them, for the average a burst of ratings shows.
    public var averageRating: Double? {
        let ratings = events.compactMap(\.rating)
        guard !ratings.isEmpty else { return nil }
        return ratings.reduce(0, +) / Double(ratings.count)
    }
}
