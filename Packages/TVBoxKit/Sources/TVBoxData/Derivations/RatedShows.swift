import Foundation

/// Every show a member has rated: with stars of their own, or by rating its seasons, which stand in until they rate the show itself.
public nonisolated struct RatedShows: Equatable, Sendable {
    /// One rating per show, newest first.
    public let rows: [ShowRating]
    /// How many season ratings stand behind each show the member hasn't rated itself.
    public let seasonCounts: [Int: Int]

    public init(ratings: [ShowRating], seasons: [SeasonRating]) {
        let rated = Set(ratings.map(\.showID))
        let byShow = Dictionary(grouping: seasons.filter { !rated.contains($0.showID) }, by: \.showID)
        seasonCounts = byShow.mapValues(\.count)
        rows = (ratings + byShow.values.compactMap(Self.standIn)).sorted { $0.ratedAt > $1.ratedAt }
    }

    /// The average of a show's season ratings, to the nearest half star, dated by the latest of them.
    private static func standIn(for seasons: [SeasonRating]) -> ShowRating? {
        guard let latest = seasons.max(by: { $0.ratedAt < $1.ratedAt }),
              let average = average(of: seasons.map(\.rating)) else { return nil }
        return ShowRating(
            id: latest.id,
            userID: latest.userID,
            showID: latest.showID,
            showName: latest.showName,
            showPosterPath: latest.showPosterPath,
            rating: (average / DataLimits.ratingStep).rounded() * DataLimits.ratingStep,
            ratedAt: latest.ratedAt
        )
    }

    /// The plain average of some ratings; nil without any.
    public static func average(of ratings: [Double]) -> Double? {
        ratings.isEmpty ? nil : ratings.reduce(0, +) / Double(ratings.count)
    }
}
