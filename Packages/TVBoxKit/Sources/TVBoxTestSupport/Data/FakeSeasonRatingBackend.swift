import Foundation
import TVBoxData

public final class FakeSeasonRatingBackend: SeasonRatingBackend, @unchecked Sendable {
    public var ratings: [SeasonRating]
    public var failure: (any Error)?

    public private(set) var upserted: [SeasonRating] = []
    public private(set) var deleted: [Int] = []

    public init(ratings: [SeasonRating] = []) {
        self.ratings = ratings
    }

    public func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating] {
        if let failure { throw failure }
        return ratings.filter { $0.userID == userID }
    }

    public func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>] {
        if let failure { throw failure }
        return ratings.filter { showIDs.contains($0.showID) }.map { WithUser(row: $0, username: "ada") }
    }

    public func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>] {
        if let failure { throw failure }
        return ratings.filter { memberIDs.contains($0.userID) }.map { WithUser(row: $0, username: "ada") }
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
