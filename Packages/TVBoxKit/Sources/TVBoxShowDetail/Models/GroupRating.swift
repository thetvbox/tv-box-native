import Foundation
import TVBoxData

/// The average star rating the group gave a show or a season.
public nonisolated struct GroupRating: Equatable, Sendable {
    public let average: Double
    public let count: Int

    public init(average: Double, count: Int) {
        self.average = average
        self.count = count
    }

    /// Everyone's rating as one; nil when nobody has rated.
    init?(_ ratings: [MemberRating]) {
        guard let average = RatedShows.average(of: ratings.map(\.rating)) else { return nil }
        self.init(average: average, count: ratings.count)
    }
}

/// One member's rating of a show or season, for the list of who rated what.
public nonisolated struct MemberRating: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let username: String?
    public let rating: Double
    public let isYou: Bool
    /// How many season ratings it's the average of, when they rated seasons but not the show itself.
    public var seasonCount: Int?
}

/// The show's rating worked out from the member's season ratings, until they rate the show itself.
public nonisolated struct EstimatedRating: Equatable, Sendable {
    public let average: Double
    public let seasonCount: Int
}
