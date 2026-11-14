import Foundation
import TVBoxData

/// A show both members rated, with each rating.
public nonisolated struct ComparedShow: Identifiable, Equatable, Sendable {
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let mine: Double
    public let theirs: Double

    public var id: Int { showID }

    public var difference: Double {
        abs(mine - theirs)
    }
}

/// How two members' ratings line up: the shows both rated, biggest disagreement first, and each member's spread of ratings.
public nonisolated struct RatingComparison: Equatable, Sendable {
    public let shared: [ComparedShow]
    public let onlyMine: Int
    public let onlyTheirs: Int
    public let mine: RatingDistribution
    public let theirs: RatingDistribution

    public init(mine: [ShowRating], theirs: [ShowRating]) {
        let theirsByShow = Dictionary(theirs.map { ($0.showID, $0) }) { first, _ in first }
        shared = mine
            .compactMap { rating in
                theirsByShow[rating.showID].map { other in
                    ComparedShow(
                        showID: rating.showID, showName: rating.showName, showPosterPath: rating.showPosterPath,
                        mine: rating.rating, theirs: other.rating
                    )
                }
            }
            .sorted { $0.difference != $1.difference ? $0.difference > $1.difference : $0.showName < $1.showName }
        onlyMine = mine.count - shared.count
        onlyTheirs = theirs.count - shared.count
        self.mine = RatingDistribution(ratings: mine)
        self.theirs = RatingDistribution(ratings: theirs)
    }

    /// How closely the shared ratings agree, from 0 to 100; a gap of the whole scale counts as no agreement.
    public var matchPercent: Int? {
        guard !shared.isEmpty else { return nil }
        let widestGap = DataLimits.maximumRating - DataLimits.ratingStep
        let agreement = shared.map { 1 - min($0.difference / widestGap, 1) }.reduce(0, +) / Double(shared.count)
        return Int((agreement * Double(SocialConstants.percent)).rounded())
    }
}

/// The share of each member's rated shows that have a genre.
public nonisolated struct GenreShare: Identifiable, Equatable, Sendable {
    public let genre: TmdbGenre
    public let mine: Double
    public let theirs: Double

    public var id: Int { genre.id }

    /// The genres the two members rate most, each as a share of each member's rated shows.
    static func top(mine: [Int], theirs: [Int], genres: [Int: [TmdbGenre]], count: Int) -> [GenreShare] {
        let mineShares = shares(of: mine, genres: genres)
        let theirShares = shares(of: theirs, genres: genres)
        return Set(mineShares.keys).union(theirShares.keys)
            .map { GenreShare(genre: $0, mine: mineShares[$0] ?? 0, theirs: theirShares[$0] ?? 0) }
            .sorted { lhs, rhs in
                let (left, right) = (lhs.mine + lhs.theirs, rhs.mine + rhs.theirs)
                return left != right ? left > right : lhs.genre.name < rhs.genre.name
            }
            .prefix(count)
            .map(\.self)
    }

    private static func shares(of shows: [Int], genres: [Int: [TmdbGenre]]) -> [TmdbGenre: Double] {
        let known = shows.compactMap { genres[$0] }
        guard !known.isEmpty else { return [:] }
        var counts: [TmdbGenre: Int] = [:]
        for genre in known.flatMap(\.self) { counts[genre, default: 0] += 1 }
        return counts.mapValues { Double($0) / Double(known.count) }
    }
}
