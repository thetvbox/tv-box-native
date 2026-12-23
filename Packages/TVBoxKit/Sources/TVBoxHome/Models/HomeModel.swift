import Foundation
import Observation
import os
import TVBoxData

/// Home: the shows the member is partway through with each one's next episode, what airs soon, and their watchlist.
@MainActor
@Observable
public final class HomeModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public internal(set) var saveError: String?
    /// Counts the episodes marked from Home, so each one gets a confirming haptic.
    public internal(set) var markedCount = 0
    var details: [Int: TmdbShowDetail] = [:]
    var seasons: [SeasonKey: TmdbSeasonDetail] = [:]
    var corrections: [Int: [EpisodeKey: String]] = [:]
    var providers: [Int: ResolvedProvider] = [:]
    var resolvedProviders: Set<Int> = []
    var failedShows: Set<Int> = []
    /// True once Home has read everything its cards need at least once.
    public internal(set) var hasEnriched = false

    @ObservationIgnored let library: UserLibrary
    @ObservationIgnored let services: HomeServices
    @ObservationIgnored var refreshedAt: Date?
    /// Shows with a mark still saving, so a quick second tap doesn't mark the episode after it too.
    @ObservationIgnored var marking: Set<Int> = []
    @ObservationIgnored let logger = Logger(subsystem: HomeConstants.subsystem, category: HomeConstants.logCategory)
    /// The library's shows as last worked out, kept until its rows change.
    @ObservationIgnored private var activityCache: LibraryActivity?

    public init(library: UserLibrary, services: HomeServices) {
        self.library = library
        self.services = services
    }

    /// The undo offer shared with every screen that changes the member's library.
    public var undo: UndoSlot { library.undo }

    public var greeting: Greeting {
        Greeting.current(now: services.now(), calendar: services.calendar)
    }

    /// Shows started but not finished, hidden, or dropped, most recently watched first; worked out again only when the library changes.
    public var nowWatching: [ShowActivity] { activity.nowWatching }

    /// Every show the library knows something about, summarized.
    var activity: LibraryActivity {
        let revisions = [
            library.ratings.revision, library.watched.revision, library.started.revision,
            library.dismissed.revision, library.dropped.revision
        ]
        if let cached = activityCache, cached.revisions == revisions { return cached }
        let shows = ShowActivitySummary.summarize(
            ratings: library.ratings.rows,
            summaries: library.watched.summaries,
            started: library.started.rows,
            dismissed: library.dismissed.rows,
            dropped: library.dropped.rows
        )
        let activity = LibraryActivity(revisions: revisions, shows: shows, nowWatching: ShowActivityFilters.nowWatching(shows))
        activityCache = activity
        return activity
    }

    /// True until the first full read places every show, since a show not yet placed would sit in Continue Watching and then move.
    public var isSettling: Bool {
        !hasEnriched && cards.contains { $0.status == nil && !$0.failedToLoad }
    }

    /// Every show in progress as a card, most recently watched first.
    public var cards: [UpNextCard] {
        sections.cards
    }

    /// Every list Home shows, worked out from the library once, so a screen reading several doesn't summarize it again for each.
    public var sections: HomeSections {
        let watching = nowWatching
        let cards = watching.map(card(for:))
        let upcoming = watching.compactMap(upcomingEpisode(for:)).sorted { ($0.day, $0.showName) < ($1.day, $1.showName) }
        let dated = Set(upcoming.map(\.showID))
        return HomeSections(
            cards: cards,
            continueWatching: cards.filter(\.isUpNext),
            upcoming: upcoming,
            waiting: cards.filter { !$0.isUpNext && !$0.hasAirDate && !dated.contains($0.id) }
        )
    }

    /// The member's own lists, newest first, for the shelf under the watchlist.
    public var lists: [ShowListSummary] {
        library.lists.lists
    }

    public var watchlist: [WatchlistItem] {
        library.watchlist.rows
    }

    /// Changes whenever Home has something new to read: another show in progress, or a season it hasn't read yet.
    public var enrichmentKey: [String] {
        nowWatching.map { String($0.showID) } + neededSeasons.map { "\($0.showID)x\($0.season)" }.sorted()
    }

    /// The season each loaded show is in, by the member's progress.
    var neededSeasons: Set<SeasonKey> {
        Set(nowWatching.compactMap { activity in
            details[activity.showID].flatMap(progress(of:)).map { SeasonKey(showID: activity.showID, season: $0.currentSeasonNumber) }
        })
    }

    func card(for activity: ShowActivity) -> UpNextCard {
        let id = activity.showID
        let show = details[id]
        let progress = show.flatMap(progress(of:))
        return UpNextCard(
            activity: activity,
            show: show,
            progress: progress,
            status: status(of: id, show: show, progress: progress),
            provider: providers[id],
            failedToLoad: failedShows.contains(id)
        )
    }

    /// How far through each season the member is, once their episodes of the show have loaded.
    func progress(of show: TmdbShowDetail) -> SeasonProgress? {
        guard library.watched.isLoaded(showID: show.id) else { return nil }
        let counts = SeasonProgressCalculator.countWatchedBySeason(library.watched.episodes(forShow: show.id))
        return SeasonProgressCalculator.compute(seasons: show.trackedSeasons, watchedBySeason: counts)
    }

    private func status(of showID: Int, show: TmdbShowDetail?, progress: SeasonProgress?) -> UpNextStatus? {
        guard let show, library.watched.isLoaded(showID: showID) else { return nil }
        guard let progress else { return show.trackedSeasons.isEmpty ? .caughtUp : nil }
        return seasons[SeasonKey(showID: showID, season: progress.currentSeasonNumber)].map { season in
            UpNext.status(
                in: season,
                watched: library.watched.watchedKeys(forShow: showID),
                corrected: corrections[showID] ?? [:],
                now: services.now(),
                calendar: services.calendar
            )
        }
    }

    private func upcomingEpisode(for activity: ShowActivity) -> UpcomingEpisode? {
        let id = activity.showID
        guard let show = details[id], let progress = progress(of: show),
              let season = seasons[SeasonKey(showID: id, season: progress.currentSeasonNumber)]
        else { return nil }
        let corrected = corrections[id] ?? [:]
        let now = services.now()
        guard let airing = UpNext.nextAiring(in: season, corrected: corrected, now: now, calendar: services.calendar) else { return nil }
        return UpcomingEpisode(showID: id, showName: show.name, episode: airing.episode, day: airing.day)
    }

    /// Loads Home the first time or after a failure; rows kept from last launch show at once and update in place.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = library.isRestored && phase == .idle ? .loaded : .loading
        await refresh()
    }

    /// Reads Home again when it was last read long enough ago that new episodes may have aired.
    public func refreshIfStale() async {
        guard let refreshedAt, services.now().timeIntervalSince(refreshedAt) > HomeConstants.staleAfterSeconds else { return }
        await refresh()
    }

    /// Reads the member's statuses and watch totals again, then everything the cards need; pull to refresh lands here.
    public func refresh() async {
        loadError = nil
        let alreadyShown = Set(nowWatching.map(\.showID))
        await withDiscardingTaskGroup { group in
            group.addTask { await self.library.reloadStatuses() }
            group.addTask { await self.library.watched.loadSummaries() }
            group.addTask { await self.library.lists.load() }
        }
        if let message = baseLoadError {
            loadError = message
            phase.fail()
            return
        }
        phase = .loaded
        refreshedAt = services.now()
        failedShows = []
        resolvedProviders = []
        await reloadEpisodes(of: alreadyShown)
        await enrich(rereadingSeasons: true)
    }

    private var baseLoadError: String? {
        let phases = [
            library.ratings.phase, library.watchlist.phase, library.started.phase, library.dismissed.phase, library.dropped.phase
        ]
        guard phases.contains(.failed) || library.watched.summariesPhase == .failed else { return nil }
        let messages = [
            library.watched.errorMessage, library.started.errorMessage, library.ratings.errorMessage, library.watchlist.errorMessage,
            library.dismissed.errorMessage, library.dropped.errorMessage
        ]
        return messages.compactMap { $0 }.first ?? DataError.unknownFailure
    }

    private func reloadEpisodes(of showIDs: Set<Int>) async {
        let ids = nowWatching.map(\.showID).filter(showIDs.contains)
        await withDiscardingTaskGroup { group in
            for id in ids { group.addTask { await self.library.watched.load(showID: id) } }
        }
    }

    public func dismissSaveError() {
        saveError = nil
    }
}

/// The library's shows summed up, with those in progress picked out, as of its rows at one moment.
nonisolated struct LibraryActivity {
    let revisions: [Int]
    let shows: [ShowActivity]
    let nowWatching: [ShowActivity]
}

/// One season of one show.
nonisolated struct SeasonKey: Hashable, Sendable {
    let showID: Int
    let season: Int
}
