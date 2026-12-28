import Foundation
import TVBoxData
import TVBoxIntents

/// The library's shows summed up, with those in progress and those finished picked out, as of its rows at one moment.
nonisolated struct LibraryActivity {
    let revisions: [Int]
    let shows: [ShowActivity]
    let nowWatching: [ShowActivity]
    let finished: Set<Int>

    init(revisions: [Int], shows: [ShowActivity]) {
        self.revisions = revisions
        self.shows = shows
        nowWatching = ShowActivityFilters.nowWatching(shows)
        finished = Set(shows.filter(\.finished).map(\.showID))
    }
}

/// One season of one show.
nonisolated struct SeasonKey: Hashable, Sendable {
    let showID: Int
    let season: Int
}

/// What the services said about the shows in progress, set together so Home redraws once for each read.
nonisolated struct HomeReadings {
    var details: [Int: TmdbShowDetail] = [:]
    var seasons: [SeasonKey: TmdbSeasonDetail] = [:]
    var corrections: [Int: [EpisodeKey: String]] = [:]
    var providers: [Int: ResolvedProvider] = [:]
    var resolvedProviders: Set<Int> = []
    var failedShows: Set<Int> = []
}

/// What Home had before a refresh, to read again; anything that arrives while it runs is new enough.
nonisolated struct HomeReread {
    static let nothing = HomeReread(episodes: [], shows: [], corrections: [], seasons: [])

    let episodes: Set<Int>
    let shows: Set<Int>
    let corrections: Set<Int>
    let seasons: Set<SeasonKey>
}

/// A show in progress with everything Home works out about it.
nonisolated struct PlacedShow {
    let card: UpNextCard
    let season: SeasonKey?
    let upcoming: UpcomingEpisode?
    let airings: [AiringEpisode]
}

/// Everything Home shows, as of the library, the readings, and the day it was worked out from.
nonisolated struct HomeContent {
    let revisions: [Int]
    let today: Date
    let sections: HomeSections
    /// The season each loaded show is in, by the member's progress.
    let neededSeasons: Set<SeasonKey>
    let enrichmentKey: [String]
    let waiting: [WaitingEpisode]
    let airings: [AiringEpisode]

    init(revisions: [Int], today: Date, shows: [PlacedShow]) {
        self.revisions = revisions
        self.today = today
        let cards = shows.map(\.card)
        let upcoming = shows.compactMap(\.upcoming).sorted { ($0.day, $0.showName) < ($1.day, $1.showName) }
        let dated = Set(upcoming.map(\.showID))
        sections = HomeSections(
            cards: cards,
            continueWatching: cards.filter(\.isUpNext),
            upcoming: upcoming,
            waiting: cards.filter { !$0.isUpNext && !$0.hasAirDate && !dated.contains($0.id) }
        )
        let needed = Set(shows.compactMap(\.season))
        neededSeasons = needed
        enrichmentKey = cards.map { String($0.id) } + needed.map { "\($0.showID)x\($0.season)" }.sorted()
        waiting = cards.compactMap(WaitingEpisode.init(card:))
        airings = shows.flatMap(\.airings)
    }
}

/// Every show the member keeps track of, each once, as of the library's rows at one moment.
nonisolated struct TrackedShows {
    let revisions: [Int]
    let shows: [ShowEntity]

    init(revisions: [Int], activity: [ShowActivity], watchlist: [WatchlistItem]) {
        self.revisions = revisions
        let known = activity.map { ShowEntity($0.show) }
        let saved = watchlist.map { ShowEntity($0.show) }
        var seen = Set<Int>()
        shows = (known + saved).filter { seen.insert($0.id).inserted }
    }
}
