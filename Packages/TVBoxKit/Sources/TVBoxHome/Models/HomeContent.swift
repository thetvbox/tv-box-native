import Foundation
import TVBoxData
import TVBoxIntents

/// The library's shows summed up, with those in progress and those finished picked out, as of its rows at one moment.
nonisolated struct LibraryActivity {
    let revisions: [Int]
    let shows: [ShowActivity]
    let nowWatching: [ShowActivity]
    let finished: Set<Int>
    /// Shows watched to the end, most recently finished first, any of which may come back.
    let recentlyFinished: [ShowActivity]

    init(revisions: [Int], shows: [ShowActivity]) {
        self.revisions = revisions
        self.shows = shows
        nowWatching = ShowActivityFilters.nowWatching(shows)
        finished = Set(shows.filter(\.finished).map(\.showID))
        recentlyFinished = Array(
            shows.filter { $0.finished && !$0.dropped && !$0.dismissed }
                .sorted { ($0.finishedAt ?? .distantPast) > ($1.finishedAt ?? .distantPast) }
                .prefix(HomeConstants.finishedShowsWatchedFor)
        )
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
    /// TVmaze's dates for each show, and what they say of the seasons read so far.
    var schedules: [Int: EpisodeSchedule] = [:]
    var corrections: [Int: [EpisodeKey: String]] = [:]
    var providers: [Int: ResolvedProvider] = [:]
    var resolvedProviders: Set<Int> = []
    /// Where single seasons stream, which can differ from the show, and which have been looked up.
    var seasonProviders: [SeasonKey: ResolvedProvider] = [:]
    var resolvedSeasons: Set<SeasonKey> = []
    /// Finished shows looked up for a new season, and those that have one with a date.
    var finishedRead: Set<Int> = []
    var returning: Set<Int> = []
    var failedShows: Set<Int> = []

    /// Works out the dates of every season read of these shows, once their schedules or seasons have changed.
    mutating func correctDates(of shows: Set<Int>, calendar: Calendar) {
        for (key, season) in seasons where shows.contains(key.showID) {
            let days = schedules[key.showID]?.days(for: season.episodes, calendar: calendar) ?? [:]
            corrections[key.showID, default: [:]].merge(days) { _, new in new }
        }
    }
}

/// What Home had before a refresh, to read again; anything that arrives while it runs is new enough.
nonisolated struct HomeReread {
    static let nothing = HomeReread(episodes: [], shows: [], schedules: [], seasons: [])

    let episodes: Set<Int>
    let shows: Set<Int>
    let schedules: Set<Int>
    let seasons: Set<SeasonKey>
}

/// A show in progress with everything Home works out about it.
nonisolated struct PlacedShow {
    let card: UpNextCard
    /// The season the member is in, once their episodes have loaded.
    let season: SeasonKey?
    /// Any other season with an episode airing about now.
    let airingSeasons: Set<SeasonKey>
    let upcoming: UpcomingEpisode?
    let airings: [AiringEpisode]
}

/// Everything Home shows, as of the library, the readings, and the day it was worked out from.
nonisolated struct HomeContent {
    let revisions: [Int]
    let today: Date
    let sections: HomeSections
    /// The season each loaded show is in, by the member's progress, and those airing now.
    let neededSeasons: Set<SeasonKey>
    /// The first of those, which a card can't do without.
    let currentSeasons: Set<SeasonKey>
    let enrichmentKey: [String]
    let waiting: [WaitingEpisode]
    let airings: [AiringEpisode]

    /// The shows in progress, and those finished with a new season on its way, which only Airing Soon lists.
    init(revisions: [Int], today: Date, shows: [PlacedShow], returning: [PlacedShow]) {
        self.revisions = revisions
        self.today = today
        let cards = shows.map(\.card)
        let upcoming = (shows + returning).compactMap(\.upcoming).sorted { ($0.day, $0.showName) < ($1.day, $1.showName) }
        let dated = Set(upcoming.map(\.showID))
        sections = HomeSections(
            cards: cards,
            continueWatching: cards.filter(\.isUpNext),
            upcoming: upcoming,
            airingCards: (cards + returning.map(\.card)).filter { dated.contains($0.id) },
            waiting: cards.filter { !$0.isUpNext && !$0.hasAirDate && !dated.contains($0.id) }
        )
        currentSeasons = Set((shows + returning).compactMap(\.season))
        let needed = (shows + returning).reduce(into: currentSeasons) { $0.formUnion($1.airingSeasons) }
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
