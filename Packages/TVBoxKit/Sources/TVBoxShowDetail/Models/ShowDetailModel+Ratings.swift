import Foundation
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// The average of the member's season ratings while the show itself is unrated.
    public var estimatedRating: EstimatedRating? {
        guard myRating == nil, !seasonRatings.isEmpty else { return nil }
        let values = seasonRatings.values.map(\.rating)
        return EstimatedRating(average: values.reduce(0, +) / Double(values.count), seasonCount: values.count)
    }

    /// The group's average for one season, with the member's own rating as it is now.
    public func seasonGroupRating(_ number: Int) -> GroupRating? {
        GroupRating.combining(
            groupSeasonRatings.filter { $0.row.seasonNumber == number },
            mine: seasonRatings[number]?.rating,
            userID: user.id,
            rating: \.rating,
            owner: \.userID
        )
    }

    /// Everyone's rating of the show, or of one season, highest first, with the member's own marked.
    public func memberRatings(season: Int? = nil) -> [MemberRating] {
        let others: [MemberRating]
        let mine: Double?
        if let season {
            others = groupSeasonRatings.filter { $0.row.seasonNumber == season }.map { rating($0.row.userID, $0.username, $0.row.rating) }
            mine = seasonRatings[season]?.rating
        } else {
            others = groupRatings.map { rating($0.row.userID, $0.username, $0.row.rating) }
            mine = myRating
        }
        let you = mine.map { MemberRating(id: user.id, username: user.username, rating: $0, isYou: true) }
        return (others.filter { $0.id != user.id } + [you].compactMap { $0 })
            .sorted { $0.rating == $1.rating ? ($0.username ?? "") < ($1.username ?? "") : $0.rating > $1.rating }
    }

    /// Friends who rated the show, highest first, without the member.
    public var friendRatings: [MemberRating] {
        memberRatings().filter { !$0.isYou }
    }

    private func rating(_ userID: UUID, _ username: String?, _ value: Double) -> MemberRating {
        MemberRating(id: userID, username: username, rating: value, isYou: false)
    }

    /// Rates the show, or clears the rating with an undo.
    public func rate(_ rating: Double?) async {
        guard let show else { return }
        if let rating {
            let row = ShowRating.draft(userID: user.id, show: show.ref, rating: rating, at: services.now())
            report(await library.ratings.save(row), library.ratings.errorMessage)
        } else {
            let message = String(localized: "Rating removed", bundle: .module)
            report(await library.ratings.remove(showID: showID, undoMessage: message), library.ratings.errorMessage)
        }
    }

    /// Rates a season, or clears its rating, putting the old rating back if saving fails.
    public func rateSeason(_ number: Int, rating: Double?) async {
        guard let show else { return }
        let previous = seasonRatings[number]
        let name = realSeasons.first { $0.seasonNumber == number }?.name
        let season = SeasonRef(number: number, name: name)
        let draft = rating.map { SeasonRating.draft(userID: user.id, show: show.ref, season: season, rating: $0, at: services.now()) }
        seasonRatings[number] = draft
        do {
            if let draft {
                seasonRatings[number] = try await services.seasonRatings.upsert(draft)
            } else {
                try await services.seasonRatings.delete(userID: user.id, showID: showID, seasonNumber: number)
            }
        } catch {
            seasonRatings[number] = previous
            errorMessage = DataError.message(for: error)
        }
    }
}
