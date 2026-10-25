import Foundation

/// Reads and writes season ratings.
public nonisolated protocol SeasonRatingBackend: Sendable {
    func fetchForShow(showID: Int) async throws -> [WithUser<SeasonRating>]
    func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>]
    func upsert(_ rating: SeasonRating) async throws -> SeasonRating
    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws
}

public extension SeasonRatingBackend {
    func fetchRecentAllUsers() async throws -> [WithUser<SeasonRating>] {
        try await fetchRecentAllUsers(limit: DataLimits.groupActivityFetch)
    }
}
