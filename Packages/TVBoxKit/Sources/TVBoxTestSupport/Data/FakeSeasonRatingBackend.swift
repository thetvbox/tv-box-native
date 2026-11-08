import Foundation
import TVBoxData

/// In-memory season ratings; it can be told to fail.
public final class FakeSeasonRatingBackend: SeasonRatingBackend, @unchecked Sendable {
    public var ratings: [SeasonRating]
    public var failure: (any Error)?

    public private(set) var upserted: [SeasonRating] = []
    public private(set) var deleted: [Int] = []

    public init(ratings: [SeasonRating] = []) {
        self.ratings = ratings
    }

    public func fetchForShow(showID: Int) async throws -> [WithUser<SeasonRating>] {
        if let failure { throw failure }
        return ratings.filter { $0.showID == showID }.map { WithUser(row: $0, username: "ada") }
    }

    public func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>] {
        if let failure { throw failure }
        return ratings.map { WithUser(row: $0, username: "ada") }
    }

    public func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        if let failure { throw failure }
        upserted.append(rating)
        return rating
    }

    public func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        if let failure { throw failure }
        deleted.append(seasonNumber)
    }
}
