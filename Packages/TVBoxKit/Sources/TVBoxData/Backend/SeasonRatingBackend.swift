import Foundation

/// Reads and writes season ratings.
public nonisolated protocol SeasonRatingBackend: Sendable {
    /// Every season one member has rated, newest first.
    func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating]
    /// Everyone's ratings of the shows' seasons.
    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>]
    func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>]
    func upsert(_ rating: SeasonRating) async throws -> SeasonRating
    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws
}

public extension SeasonRatingBackend {
    func fetch(userID: UUID) async throws -> [SeasonRating] {
        try await fetch(userID: userID, limit: DataLimits.activityFetch)
    }

    func fetchRecentAllUsers() async throws -> [WithUser<SeasonRating>] {
        try await fetchRecentAllUsers(limit: DataLimits.groupActivityFetch)
    }
}
