import Foundation
import Observation
import os
import TVBoxData
import TVBoxIntents

/// Home: the shows the member is partway through with each one's next episode, what airs soon, and their watchlist.
@MainActor
@Observable
public final class HomeModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public internal(set) var saveError: String?
    /// Counts the episodes marked from Home, so each one gets a confirming haptic.
    public internal(set) var markedCount = 0
    /// What the services said about the shows in progress.
    var readings = HomeReadings() {
        didSet { readingsRevision &+= 1 }
    }
    private var readingsRevision = 0
    /// True once Home has read everything its cards need at least once.
    public internal(set) var hasEnriched = false

    @ObservationIgnored let library: UserLibrary
    @ObservationIgnored let services: HomeServices
    @ObservationIgnored var refreshedAt: Date?
    /// Shows with a mark still saving, so a quick second tap doesn't mark the episode after it too.
    @ObservationIgnored var marking: Set<Int> = []
    @ObservationIgnored let logger = Logger(subsystem: HomeConstants.subsystem, category: HomeConstants.logCategory)
    /// The read of what the cards need that is running, so the next one waits for it instead of asking for the same things.
    @ObservationIgnored var enriching: Task<Void, Never>?
    /// The library's shows as last worked out, kept until its rows change.
    @ObservationIgnored private var activityCache: LibraryActivity?
    /// Everything Home shows as last worked out, kept until something it came from changes.
    @ObservationIgnored private var contentCache: HomeContent?
    @ObservationIgnored private var trackedCache: TrackedShows?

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
            library.ratings.revision, library.watched.totalsRevision, library.started.revision,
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
        let activity = LibraryActivity(revisions: revisions, shows: shows)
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
        content.sections
    }

    /// Everything Home shows, worked out again only when the library, the readings, or the day changes.
    var content: HomeContent {
        let activity = activity
        let revisions = activity.revisions + [library.watched.revision, readingsRevision]
        let today = services.calendar.startOfDay(for: services.now())
        if let cached = contentCache, cached.revisions == revisions, cached.today == today { return cached }
        let content = HomeContent(
            revisions: revisions,
            today: today,
            shows: activity.nowWatching.map(placed),
            returning: activity.recentlyFinished.filter { readings.returning.contains($0.showID) }.map(placed)
        )
        contentCache = content
        return content
    }

    /// Every show the member has watched, rated, started, set aside, or saved, each once.
    public var trackedShows: [ShowEntity] {
        let activity = activity
        let revisions = activity.revisions + [library.watchlist.revision]
        if let cached = trackedCache, cached.revisions == revisions { return cached.shows }
        let tracked = TrackedShows(revisions: revisions, activity: activity.shows, watchlist: library.watchlist.rows)
        trackedCache = tracked
        return tracked.shows
    }

    /// Whether the member has yet to watch, start, rate, or save anything, so Home offers shows to begin with.
    public var hasNoShows: Bool { trackedShows.isEmpty }

    /// The member's own lists, newest first, for the shelf under the watchlist.
    public var lists: [ShowListSummary] {
        library.lists.lists
    }

    public var watchlist: [WatchlistItem] {
        library.watchlist.rows
    }

    /// Changes whenever Home has something new to read: another show in progress, or a season it hasn't read yet.
    public var enrichmentKey: [String] {
        content.enrichmentKey
    }

    /// A show in progress with its card, its next airing, and the season the member is in.
    private func placed(_ activity: ShowActivity) -> PlacedShow {
        let id = activity.showID
        let show = readings.details[id]
        let progress = show.flatMap(progress(of:))
        let season = progress.map { SeasonKey(showID: id, season: $0.currentSeasonNumber) }
        let card = UpNextCard(
            activity: activity,
            show: show,
            progress: progress,
            status: status(of: id, show: show, progress: progress),
            provider: provider(of: id, in: season, show: show),
            failedToLoad: readings.failedShows.contains(id)
        )
        let onNow = show?.airingSeasons(now: services.now(), calendar: services.calendar) ?? []
        let airing = Set(onNow.map { SeasonKey(showID: id, season: $0) })
        let airings = airings(of: show, in: airing.union([season].compactMap(\.self)))
        return PlacedShow(
            card: card,
            season: season,
            airingSeasons: airing,
            upcoming: upcomingEpisode(of: card, among: airings),
            airings: airings.map { AiringEpisode(show: card.show?.ref ?? activity.show, airing: $0) }
        )
    }

    /// Where the season the member is in streams, once that's been asked, so a card never names one service and then another.
    private func provider(of showID: Int, in season: SeasonKey?, show: TmdbShowDetail?) -> ResolvedProvider? {
        if let season, let found = readings.seasonProviders[season] { return found }
        let isSettled = hasEnriched || season.map(readings.resolvedSeasons.contains) == true || (show?.trackedSeasons.count ?? 0) == 1
        return isSettled ? readings.providers[showID] : nil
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
        return readings.seasons[SeasonKey(showID: showID, season: progress.currentSeasonNumber)].map { season in
            UpNext.status(
                in: season,
                watched: library.watched.watchedKeys(forShow: showID),
                corrected: readings.corrections[showID] ?? [:],
                now: services.now(),
                calendar: services.calendar
            )
        }
    }

    /// Loads Home the first time or after a failure; rows kept from last launch show at once and update in place.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = library.isRestored && phase == .idle ? .loaded : .loading
        await read(.unlessRecent)
    }

    /// Reads Home again when it was last read long enough ago that new episodes may have aired.
    public func refreshIfStale() async {
        guard let refreshedAt, services.now().timeIntervalSince(refreshedAt) > HomeConstants.staleAfterSeconds else { return }
        // Left before its first read finished, Home takes what that read brought.
        await read(refreshedAt == .distantPast ? .unlessRecent : .always)
    }

    /// Reads Home again; pull to refresh lands here.
    public func refresh() async {
        await read(.always)
    }

    /// Reads the member's statuses and watch totals, then everything the cards need.
    private func read(_ reread: Reread) async {
        guard !library.isClosed else { return }
        loadError = nil
        let known = HomeReread(
            episodes: Set(nowWatching.map(\.showID).filter(library.watched.isLoaded)),
            shows: Set(readings.details.keys),
            schedules: Set(readings.schedules.keys),
            seasons: Set(readings.seasons.keys)
        )
        await library.refresh(reread)
        guard !Task.isCancelled else {
            if phase == .loading { phase = .idle }
            refreshedAt = .distantPast
            return
        }
        if let message = baseLoadError {
            loadError = message
            phase.fail()
            // Rows kept from last launch are still old, so coming back to the app reads again.
            refreshedAt = refreshedAt ?? .distantPast
            return
        }
        phase = .loaded
        refreshedAt = services.now()
        readings.failedShows = []
        readings.resolvedProviders = []
        readings.resolvedSeasons = []
        readings.finishedRead = []
        await enrich(rereading: known)
    }

    private var baseLoadError: String? {
        guard library.watched.summariesPhase != .failed else { return library.watched.errorMessage ?? DataError.unknownFailure }
        return library.statusError
    }

    public func dismissSaveError() {
        saveError = nil
    }
}
