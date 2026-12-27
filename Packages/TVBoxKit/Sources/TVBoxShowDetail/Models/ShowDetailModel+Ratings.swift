import Foundation
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// The average of the member's season ratings while the show itself is unrated.
    public var estimatedRating: EstimatedRating? {
        guard myRating == nil else { return nil }
        let values = seasonRatings.values.map(\.rating)
        return RatedShows.average(of: values).map { EstimatedRating(average: $0, seasonCount: values.count) }
    }

    /// The member's and their friends' average for one season, with the member's own rating as it is now.
    public func seasonGroupRating(_ number: Int) -> GroupRating? {
        GroupRating(memberRatings(season: number))
    }

    /// The member's and their friends' ratings of the show, or of one season, highest first, with the member's own marked.
    public func memberRatings(season: Int? = nil) -> [MemberRating] {
        (friends(season: season) + [mine(season: season)].compactMap { $0 })
            .sorted { $0.rating == $1.rating ? ($0.username ?? "") < ($1.username ?? "") : $0.rating > $1.rating }
    }

    /// The member's own rating, or for a show they only rated season by season, the average of those.
    private func mine(season: Int?) -> MemberRating? {
        if let season {
            return seasonRatings[season].map { MemberRating(id: user.id, username: user.username, rating: $0.rating, isYou: true) }
        }
        let estimate = estimatedRating
        return (myRating ?? estimate?.average).map {
            MemberRating(id: user.id, username: user.username, rating: $0, isYou: true, seasonCount: estimate?.seasonCount)
        }
    }

    /// The ratings of the people followed; whoever only rated seasons counts for the show with their average.
    private func friends(season: Int?) -> [MemberRating] {
        let friends = followedIDs
        let seasons = groupRatings.seasons.filter { friends.contains($0.row.userID) }
        if let season {
            return seasons.filter { $0.row.seasonNumber == season }.map { rating($0.row.userID, $0.username, $0.row.rating) }
        }
        let shows = groupRatings.shows.filter { friends.contains($0.row.userID) }
        let rated = Set(shows.map(\.row.userID))
        let bySeason = Dictionary(grouping: seasons.filter { !rated.contains($0.row.userID) }, by: \.row.userID)
        let averages = bySeason.compactMap { userID, ratings in
            RatedShows.average(of: ratings.map(\.row.rating)).map { average in
                MemberRating(id: userID, username: ratings.first?.username, rating: average, isYou: false, seasonCount: ratings.count)
            }
        }
        return shows.map { rating($0.row.userID, $0.username, $0.row.rating) } + averages
    }

    /// Friends who rated the show, highest first, without the member.
    public var friendRatings: [MemberRating] {
        memberRatings().filter { !$0.isYou }
    }

    /// Only people followed are named on a show's page, though the server also sends anyone open to everyone.
    var followedIDs: Set<UUID> {
        Set(library.follows.following.map(\.followedID))
    }

    private func rating(_ userID: UUID, _ username: String?, _ value: Double) -> MemberRating {
        MemberRating(id: userID, username: username, rating: value, isYou: false)
    }

    /// Rates the show, or clears the rating with an undo.
    public func rate(_ rating: Double?) async {
        guard let show else { return }
        if let rating {
            guard isAllowed(.rate(rating)) else { return }
            let row = ShowRating.draft(userID: user.id, show: show.ref, rating: rating, at: services.now())
            report(await library.ratings.save(row), library.ratings.errorMessage)
        } else {
            let message = String(localized: "Rating removed", bundle: .module)
            report(await library.ratings.remove(showID: showID, undoMessage: message), library.ratings.errorMessage)
        }
    }

    /// Rates a season, or clears its rating.
    public func rateSeason(_ number: Int, rating: Double?) async {
        guard let show else { return }
        guard let rating else {
            report(await library.seasonRatings.remove(showID: showID, season: number), library.seasonRatings.errorMessage)
            return
        }
        guard isAllowed(.rateSeason(number, rating: rating)) else { return }
        let season = SeasonRef(number: number, name: realSeasons.first { $0.seasonNumber == number }?.name)
        let row = SeasonRating.draft(userID: user.id, show: show.ref, season: season, rating: rating, at: services.now())
        report(await library.seasonRatings.save(row), library.seasonRatings.errorMessage)
    }

    /// What the page asks the member to rate, right when they've just finished it: the show once it's all watched, or its last season.
    public var ratingAsk: RatingAsk? {
        guard phase == .loaded, let progress, myRating == nil else { return nil }
        if tracking.isFinished { return .show }
        let current = progress.segments.first { $0.seasonNumber == progress.currentSeasonNumber }
        guard let current, current.watched == 0,
              let last = progress.segments.last(where: { $0.seasonNumber < current.seasonNumber }), last.isComplete,
              seasonRatings[last.seasonNumber] == nil else { return nil }
        return .season(last.seasonNumber)
    }
}

/// What a show's page asks its member to rate.
public nonisolated enum RatingAsk: Hashable, Sendable {
    case show
    case season(Int)
}
