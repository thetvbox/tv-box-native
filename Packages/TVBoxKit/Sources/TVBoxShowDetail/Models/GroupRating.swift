import Foundation
import TVBoxData

/// The average star rating the group gave a show.
public nonisolated struct GroupRating: Equatable, Sendable {
    public let average: Double
    public let count: Int

    /// Averages everyone's rating, with the member's own as they are now in place of what was loaded.
    static func combining(_ ratings: [WithUser<ShowRating>], mine: ShowRating?, userID: UUID) -> GroupRating? {
        let values = ratings.map(\.row).filter { $0.userID != userID }.map(\.rating) + [mine?.rating].compactMap { $0 }
        guard !values.isEmpty else { return nil }
        return GroupRating(average: values.reduce(0, +) / Double(values.count), count: values.count)
    }
}
