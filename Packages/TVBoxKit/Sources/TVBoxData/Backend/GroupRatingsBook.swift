import Foundation
import os

/// Everyone's ratings of one show and of its seasons.
public nonisolated struct GroupRatings: Equatable, Sendable {
    public var shows: [WithUser<ShowRating>] = []
    public var seasons: [WithUser<SeasonRating>] = []

    public init() {}
}

/// The group's ratings of each show, kept for the session so a page opens with them while they're read again.
public nonisolated final class GroupRatingsBook: Sendable {
    private let shows: any ShowRowBackend<ShowRating>
    private let seasons: any SeasonRatingBackend
    private let known = OSAllocatedUnfairLock(initialState: [Int: GroupRatings]())
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public init(shows: any ShowRowBackend<ShowRating>, seasons: any SeasonRatingBackend) {
        self.shows = shows
        self.seasons = seasons
    }

    /// The show's ratings, if they were read this session.
    public func known(showID: Int) -> GroupRatings? {
        known.withLock { $0[showID] }
    }

    /// The show's ratings as they are now.
    public func read(showID: Int) async throws -> GroupRatings {
        try await read(showIDs: [showID])[showID] ?? GroupRatings()
    }

    /// Reads many shows' ratings in one go; a failure only means each page reads its own.
    public func readAhead(showIDs: [Int]) async {
        let missing = Array(Set(showIDs).filter { known(showID: $0) == nil })
        guard !missing.isEmpty else { return }
        do {
            _ = try await read(showIDs: missing)
        } catch {
            logger.error("Group ratings failed to read ahead: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func read(showIDs: [Int]) async throws -> [Int: GroupRatings] {
        async let showRows = shows.fetchForShows(showIDs: showIDs)
        async let seasonRows = seasons.fetchForShows(showIDs: showIDs)
        var read = Dictionary(uniqueKeysWithValues: showIDs.map { ($0, GroupRatings()) })
        for rating in try await showRows { read[rating.row.showID]?.shows.append(rating) }
        for rating in try await seasonRows { read[rating.row.showID]?.seasons.append(rating) }
        let ratings = read
        known.withLock { $0.merge(ratings) { _, new in new } }
        return ratings
    }
}
