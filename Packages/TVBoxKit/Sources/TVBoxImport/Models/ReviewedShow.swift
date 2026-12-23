import Foundation
import TVBoxData

/// A season the member can say they've seen, with its poster and how many episodes it has.
public nonisolated struct ReviewedSeason: Identifiable, Equatable, Sendable {
    public let number: Int
    public let posterPath: String?
    public let episodeCount: Int

    public init(number: Int, posterPath: String?, episodeCount: Int) {
        self.number = number
        self.posterPath = posterPath
        self.episodeCount = episodeCount
    }

    public var id: Int { number }
}

/// A show found on TMDB and the episodes coming in for it, with other shows its name could mean when the match isn't clear.
public nonisolated struct ReviewedShow: Identifiable, Equatable, Sendable {
    let match: MatchedShow
    /// The seasons that have aired, without specials.
    public private(set) var seasons: [ReviewedSeason]
    public private(set) var episodes: [ImportedEpisode]
    /// Other shows the name could mean, best first; empty when the match is clear.
    public private(set) var alternatives: [ShowRef]
    /// True when TMDB had more than one show by this name, or none exactly, so it's worth a look.
    public private(set) var isUncertain: Bool
    /// True once the member chose to keep it for later on their watchlist.
    public private(set) var isForLater = false
    /// Whether it was recognized from a picture of its poster, and the season whose poster that was.
    public internal(set) var isPictured = false
    public internal(set) var picturedSeason: Int?
    /// What was read for it, kept so it can be read again as another show.
    let claims: [WatchClaim]

    init(match: MatchedShow, episodes: [ImportedEpisode], claims: [WatchClaim]) {
        self.match = match
        self.episodes = episodes
        self.claims = claims
        alternatives = match.alternatives
        isUncertain = !match.isExact
        seasons = match.seasons.filter { season in
            season.seasonNumber > 0 && season.episodeCount > 0 && season.airDate.map { !AirDates.isFuture($0) } ?? false
        }.map { ReviewedSeason(number: $0.seasonNumber, posterPath: $0.posterPath, episodeCount: $0.episodeCount) }
    }

    // periphery:ignore - the review's previews in the app build one
    public init(show: ShowRef, seasons: [ReviewedSeason], episodes: [ImportedEpisode], alternatives: [ShowRef] = []) {
        let match = MatchedShow(show: show, totalEpisodes: nil, alternatives: alternatives, isExact: alternatives.isEmpty, seasons: [])
        self.init(match: match, episodes: episodes, claims: [])
        self.seasons = seasons
    }

    public var id: Int { show.id }
    public var show: ShowRef { match.show }
    public var totalEpisodes: Int? { match.totalEpisodes }
    /// The year it began.
    public var year: Int? { match.year }

    /// True while it's only a name: nothing to add, and not saved for later.
    public var isUndecided: Bool {
        episodes.isEmpty && !isForLater
    }

    public var undatedCount: Int {
        episodes.count { $0.watchedAt == nil }
    }

    /// How many of a season's episodes are coming in.
    public func episodeCount(inSeason number: Int) -> Int {
        episodes.count { $0.season == number }
    }

    /// The same show with its match confirmed by the member.
    var confirmed: ReviewedShow {
        var show = self
        show.isUncertain = false
        show.alternatives = []
        return show
    }

    /// The same show kept for the watchlist, with nothing marked watched.
    var forLater: ReviewedShow {
        var show = self
        show.episodes = []
        show.isForLater = true
        return show
    }

    /// The same show with other episodes coming in, each keeping a date it already had.
    func with(episodes chosen: [ImportedEpisode]) -> ReviewedShow {
        let dated = Dictionary(episodes.map { (EpisodeKey(season: $0.season, episode: $0.episode), $0) }) { first, _ in first }
        var show = self
        show.episodes = chosen.map { dated[EpisodeKey(season: $0.season, episode: $0.episode)] ?? $0 }
        show.isForLater = false
        return show
    }

    /// Two reads of the same show as one, each episode once with its earliest date.
    func adding(_ other: ReviewedShow) -> ReviewedShow {
        let id = ImportedShowID(tmdb: show.id, tvdb: nil, title: show.name)
        let watches = (episodes + other.episodes).map {
            ImportedEpisode(show: id, season: $0.season, episode: $0.episode, watchedAt: $0.watchedAt, runtimeMinutes: $0.runtimeMinutes)
        }
        let merged = ImportedHistory(source: .document, watches: watches).shows.first?.episodes ?? []
        var both = ReviewedShow(match: match, episodes: merged, claims: claims + other.claims)
        both.isUncertain = isUncertain && other.isUncertain
        both.alternatives = both.isUncertain ? alternatives : []
        both.isForLater = merged.isEmpty && (isForLater || other.isForLater)
        both.isPictured = isPictured || other.isPictured
        both.picturedSeason = picturedSeason ?? other.picturedSeason
        return both
    }
}

/// A name that was read and TMDB has no show by, kept with what was watched so the member can point it at the right show.
public nonisolated struct MissingShow: Identifiable, Equatable, Sendable {
    public let title: String
    let claims: [WatchClaim]
    let episodes: [ImportedEpisode]

    init(title: String, claims: [WatchClaim] = [], episodes: [ImportedEpisode] = []) {
        self.title = title
        self.claims = claims
        self.episodes = episodes
    }

    // periphery:ignore - the review's previews in the app build one
    public init(title: String) {
        self.init(title: title, claims: [])
    }

    public var id: String { title }
}
