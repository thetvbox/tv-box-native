import Foundation

/// Reads and writes season ratings.
public nonisolated protocol SeasonRatingBackend: Sendable {
    /// Every season one member has rated, newest first.
    func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating]
    /// Everyone's ratings of the shows' seasons.
    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>]
    /// The given members' season ratings, each with their username.
    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>]
    func upsert(_ rating: SeasonRating) async throws -> SeasonRating
    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws
}

public extension SeasonRatingBackend {
    func fetch(userID: UUID) async throws -> [SeasonRating] {
        try await fetch(userID: userID, limit: DataLimits.activityFetch)
    }
}
