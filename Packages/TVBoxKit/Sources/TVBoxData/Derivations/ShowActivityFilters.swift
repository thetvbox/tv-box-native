import Foundation

/// How the history list is ordered.
public nonisolated enum HistorySort: Sendable {
    case recent, rating, finished, name, platform
}

/// Picks and orders the subsets of a user's show activity the app displays.
public nonisolated enum ShowActivityFilters {
    /// In-progress shows, most recently watched or started first.
    public static func nowWatching(_ activities: [ShowActivity]) -> [ShowActivity] {
        activities
            .filter { ($0.watchedCount > 0 || $0.started) && !$0.finished && !$0.dismissed && !$0.dropped }
            .compactMap { activity in activity.latestProgressAt.map { (activity, $0) } }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    /// "Done with it" shows: finished, or rated without ever tracking episodes.
    public static func watchHistory(_ activities: [ShowActivity]) -> [ShowActivity] {
        activities.filter { $0.finished || ($0.rating != nil && $0.watchedCount == 0 && !$0.started) }
    }

    public static func sortHistory(_ entries: [ShowActivity], by sort: HistorySort) -> [ShowActivity] {
        switch sort {
        case .rating: entries.sorted { ($0.rating ?? -1) > ($1.rating ?? -1) }
        case .name: entries.sorted { $0.showName.localizedCompare($1.showName) == .orderedAscending }
        case .finished: entries.sorted(by: finishedOrder)
        case .recent, .platform: entries.sorted { recentDate($0) > recentDate($1) }
        }
    }

    private static func recentDate(_ activity: ShowActivity) -> Date {
        activity.finishedAt ?? activity.ratedAt ?? .distantPast
    }

    private static func finishedOrder(_ lhs: ShowActivity, _ rhs: ShowActivity) -> Bool {
        switch (lhs.finishedAt, rhs.finishedAt) {
        case let (left?, right?): left > right
        case (.some, nil): true
        case (nil, .some): false
        case (nil, nil): lhs.showName.localizedCompare(rhs.showName) == .orderedAscending
        }
    }
}
