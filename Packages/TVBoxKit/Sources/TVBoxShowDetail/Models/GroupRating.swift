import Foundation
import TVBoxData

/// The average star rating the group gave a show or a season.
public nonisolated struct GroupRating: Equatable, Sendable {
    public let average: Double
    public let count: Int

    /// Averages everyone's rating, with the member's own as it is now in place of what was loaded.
    static func combining<Row>(
        _ ratings: [WithUser<Row>], mine: Double?, userID: UUID, rating: (Row) -> Double, owner: (Row) -> UUID
    ) -> GroupRating? {
        let values = ratings.map(\.row).filter { owner($0) != userID }.map(rating) + [mine].compactMap { $0 }
        guard !values.isEmpty else { return nil }
        return GroupRating(average: values.reduce(0, +) / Double(values.count), count: values.count)
    }
}

/// One member's rating of a show or season, for the list of who rated what.
public nonisolated struct MemberRating: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let username: String?
    public let rating: Double
    public let isYou: Bool
}

/// The show's rating worked out from the member's season ratings, until they rate the show itself.
public nonisolated struct EstimatedRating: Equatable, Sendable {
    public let average: Double
    public let seasonCount: Int
}
