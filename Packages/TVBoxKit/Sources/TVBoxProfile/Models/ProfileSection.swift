import Foundation
import TVBoxData

/// The parts of a profile below the stats.
public nonisolated enum ProfileSection: Hashable, Sendable, CaseIterable {
    case diary, history, watchlist, dropped, lists
}

/// How finished shows are ordered: most recent, best rated, finished date, name, or grouped by service.
public nonisolated enum HistoryOrder: Hashable, Sendable, CaseIterable {
    case recent, rating, finished, name, service
}

/// Finished shows streaming on one service, or on none.
public nonisolated struct ServiceGroup: Identifiable, Equatable, Sendable {
    public let provider: ResolvedProvider?
    public let shows: [ShowActivity]

    public var id: String { provider?.name ?? "" }
}
