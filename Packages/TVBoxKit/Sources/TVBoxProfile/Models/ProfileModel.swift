import Foundation
import Observation
import TVBoxData

/// The member's own profile: stats, the rating spread, the diary, finished shows, the watchlist, dropped shows, lists, and follows.
@MainActor
@Observable
public final class ProfileModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public internal(set) var saveError: String?
    public private(set) var diary: [DiaryEntry] = []
    public private(set) var undatedDiary: [DiaryEntry] = []
    public private(set) var providers: [Int: ResolvedProvider] = [:]
    public private(set) var platformNames: [Int: Set<String>] = [:]
    /// The logos of the services those shows are on, by the name people call each.
    public private(set) var serviceLogos: [String: String] = [:]
    public private(set) var detailsPhase: LoadPhase = .idle
    /// The day the page is drawn for, which decides Watch Time's year and whether Year in Review has its card.
    public private(set) var today: Date
    private(set) var details: [Int: TmdbShowDetail] = [:]
    /// The activity that suits each of the shows watched longest, by the show's id.
    var activityMatches: [Int: String] = [:]
    /// The shows asked about since the app opened, so one without an answer isn't asked about again.
    @ObservationIgnored var askedActivities: Set<Int> = []
    @ObservationIgnored private(set) var datedWatched: [EpisodeWatched] = []
    @ObservationIgnored private var undatedRows: [UndatedShowWatchSummary] = []
    @ObservationIgnored private var refreshedAt: Date?
    /// The library as it stood when the diary was last read.
    @ObservationIgnored private var readRevisions: [Int] = []
    @ObservationIgnored private var historyCache: (revisions: [Int], shows: [ShowActivity])?
    @ObservationIgnored private var unratedCache: (revisions: [Int], shows: [ShowActivity])?
    /// Every rated show as last worked out, kept until a show's or a season's rating changes.
    @ObservationIgnored private var ratedCache: (revisions: [Int], shows: RatedShows)?
    /// The stats and rating chart as last worked out, kept until ratings or watches change.
    @ObservationIgnored private var statsCache: (revisions: [Int], summary: ProfileSummary)?
    /// Watch Time as last worked out, kept until watches, the diary's rows, or the year change.
    @ObservationIgnored private var watchTimeCache: (revisions: [Int], breakdown: WatchTimeBreakdown)?
    /// Counts each time the diary's rows are replaced, so Watch Time knows to total them again.
    private var diaryRevision = 0

    @ObservationIgnored let library: UserLibrary
    @ObservationIgnored let services: ProfileServices

    /// Reads what was kept from last time, away from the main thread; nil when it was restored already or nothing is kept.
    @ObservationIgnored private var readKept: (@Sendable () async -> LibrarySnapshot?)?

    public init(library: UserLibrary, services: ProfileServices, readKept: (@Sendable () async -> LibrarySnapshot?)? = nil) {
        self.library = library
        self.services = services
        today = services.now()
        self.readKept = readKept
    }

    /// The undo offer shared with every screen that changes the member's library.
    public var undo: UndoSlot { library.undo }

    public var stats: ProfileStats {
        summary.stats
    }

    public var ratings: RatingDistribution {
        summary.ratings
    }

    /// Every show with stars, counting one whose seasons are rated until the show itself is.
    public var rated: RatedShows {
        let revisions = [library.ratings.revision, library.seasonRatings.revision]
        if let cached = ratedCache, cached.revisions == revisions { return cached.shows }
        let shows = RatedShows(ratings: library.ratings.rows, seasons: library.seasonRatings.rows)
        ratedCache = (revisions, shows)
        return shows
    }

    /// Finished shows still without a rating, latest first, for Profile to ask about.
    public var unrated: [ShowActivity] {
        let revisions = historyRevisions
        if let cached = unratedCache, cached.revisions == revisions { return cached.shows }
        let known = Set(rated.rows.map(\.showID))
        let shows = ShowActivityFilters.sortHistory(history.filter { !known.contains($0.showID) }, by: .finished)
        unratedCache = (revisions, shows)
        return shows
    }

    /// The counts and the rating chart, worked out again only after a rating or a watch changes.
    private var summary: ProfileSummary {
        let revisions = [library.ratings.revision, library.seasonRatings.revision, library.watched.totalsRevision]
        if let cached = statsCache, cached.revisions == revisions { return cached.summary }
        let rated = rated.rows
        let summary = ProfileSummary(
            stats: ProfileStats(ratings: rated, summaries: library.watched.summaries),
            ratings: RatingDistribution(ratings: rated)
        )
        statsCache = (revisions, summary)
        return summary
    }

    /// Episodes and hours all time, year by year, and without a date, worked out again only after the watches change.
    public func watchTime() -> WatchTimeBreakdown {
        let calendar = Calendar.localGregorian
        let year = calendar.component(.year, from: today)
        let revisions = [library.watched.totalsRevision, diaryRevision, year]
        if let cached = watchTimeCache, cached.revisions == revisions { return cached.breakdown }
        let breakdown = WatchTimeBreakdown(
            summaries: library.watched.summaries,
            dated: datedWatched,
            undated: undatedRows,
            currentYear: year,
            calendar: calendar
        )
        watchTimeCache = (revisions, breakdown)
        return breakdown
    }

    /// Shows the member is done with, finished or rated without tracking, worked out again only after a rating, watch, or start changes.
    public var history: [ShowActivity] {
        let revisions = historyRevisions
        if let cached = historyCache, cached.revisions == revisions { return cached.shows }
        // Rating a season says nothing about being done with the show, so those stars only join shows with episodes watched.
        let tracked = Set(library.watched.summaries.map(\.showID))
        let rated = rated
        let shows = ShowActivityFilters.watchHistory(ShowActivitySummary.summarize(
            ratings: rated.rows.filter { rated.seasonCounts[$0.showID] == nil || tracked.contains($0.showID) },
            summaries: library.watched.summaries,
            started: library.started.rows
        ))
        historyCache = (revisions, shows)
        return shows
    }

    private var historyRevisions: [Int] {
        [library.ratings.revision, library.seasonRatings.revision, library.watched.totalsRevision, library.started.revision]
    }

    public var watchlist: [WatchlistItem] { library.watchlist.rows }
    public var dropped: [ShowDropped] { library.dropped.rows }
    public var lists: [ShowListSummary] { library.lists.lists }
    public var followingCount: Int { library.follows.following.count }
    public var followerCount: Int { library.follows.followers.count }

    /// Reads who follows the member and whom they follow again, after someone follows or unfollows them.
    public func reloadFollows() async {
        await library.follows.load()
    }

    /// Loads the profile the first time or after a failure; rows kept from last launch show at once and update in place.
    public func load() async {
        guard phase.needsLoad else { return }
        let isFirst = phase == .idle
        if let readKept {
            phase = .loading
            self.readKept = nil
            if let kept = await readKept() { show(kept) }
        }
        phase = library.isRestored && isFirst ? .loaded : .loading
        await read(.unlessRecent)
    }

    /// The library's rows and the diary's, to keep for the next launch.
    public var snapshot: LibrarySnapshot {
        var kept = library.snapshot
        kept.dated = datedWatched
        kept.undated = undatedRows
        kept.activityMatches = activityMatches
        return kept
    }

    /// Fills the library and the diary from rows kept last time, before anything is read.
    public func restore(_ kept: LibrarySnapshot) {
        guard phase == .idle else { return }
        show(kept)
    }

    private func show(_ kept: LibrarySnapshot) {
        library.restore(kept)
        datedWatched = kept.dated
        undatedRows = kept.undated
        activityMatches = kept.activityMatches ?? [:]
        diaryRevision += 1
        diary = DiaryBuilder.entries(ratings: library.ratings.rows, watched: kept.dated, rewatches: library.rewatches.rewatches)
        undatedDiary = DiaryBuilder.undatedEntries(kept.undated)
    }

    /// Moves the page on to a new day, so December's card and January's new year appear without opening the app again.
    public func dayChanged() {
        today = services.now()
    }

    /// Reads a profile already on screen again in place when it was read a while ago, or when something in its diary changed since.
    public func refreshIfStale(now: Date = .now) async {
        guard phase == .loaded, let refreshedAt else { return }
        let isOld = now.timeIntervalSince(refreshedAt) > ProfileConstants.staleAfterSeconds
        guard isOld || readRevisions != diaryRevisions else { return }
        await read(isOld && refreshedAt != .distantPast ? .always : .unlessRecent)
    }

    /// Goes up with every rating, watch, or rewatch, which the diary and the year's Watch Time are read apart from.
    private var diaryRevisions: [Int] {
        [library.ratings.revision, library.watched.revision, library.rewatches.rewatches.count]
    }

    /// Reads the profile again; pull to refresh lands here.
    public func refresh() async {
        await read(.always)
    }

    /// Reads the library's part of the profile, then the diary's.
    private func read(_ reread: Reread) async {
        guard !library.isClosed else { return }
        loadError = nil
        let userID = library.userID
        let watched = services.watched
        async let diaryRows = Self.read { try await watched.fetchRecent(userID: userID, datedOnly: true) }
        async let undatedRead = Self.read { try await watched.fetchUndatedSummaries(userID: userID) }
        await withDiscardingTaskGroup { group in
            group.addTask { await self.library.refresh(reread) }
            group.addTask { await self.library.follows.load(reread) }
        }
        let (dated, undated) = await (diaryRows, undatedRead)
        guard !Task.isCancelled else {
            if phase == .loading { phase = .idle }
            refreshedAt = .distantPast
            return
        }
        if let message = baseLoadError ?? dated.error ?? undated.error {
            loadError = message
            phase.fail()
            // Rows kept from last launch are still old, so coming back to the page reads again.
            refreshedAt = refreshedAt ?? .distantPast
            return
        }
        datedWatched = dated.rows
        undatedRows = undated.rows
        diaryRevision += 1
        diary = DiaryBuilder.entries(ratings: library.ratings.rows, watched: dated.rows, rewatches: library.rewatches.rewatches)
        undatedDiary = DiaryBuilder.undatedEntries(undated.rows)
        phase = .loaded
        refreshedAt = .now
        readRevisions = diaryRevisions
        if detailsPhase == .loaded { detailsPhase = .idle }
        await loadProviders()
    }

    private var baseLoadError: String? {
        if let message = library.statusError { return message }
        let stores: [(phase: LoadPhase, message: String?)] = [
            (library.watched.summariesPhase, library.watched.errorMessage),
            (library.follows.phase, library.follows.errorMessage),
            (library.lists.phase, library.lists.errorMessage)
        ]
        return stores.first { $0.phase == .failed }.map { $0.message ?? DataError.unknownFailure }
    }

    private nonisolated static func read<Row: Sendable>(_ fetch: @Sendable () async throws -> [Row]) async -> Fetched<Row> {
        do {
            return Fetched(rows: try await fetch(), error: nil)
        } catch {
            return Fetched(rows: [], error: DataError.message(for: error))
        }
    }

    /// Learns where each finished, saved, and dropped show streams, for the service order, filter, and badges.
    private func loadProviders() async {
        let shown = history.map(\.showID) + watchlist.map(\.showID) + dropped.map(\.showID)
        let ids = Array(Set(shown)).filter { platformNames[$0] == nil }.sorted()
        guard !ids.isEmpty else { return }
        let found = await services.streaming.lookup(ids, region: services.region)
        providers.merge(found.badges) { _, new in new }
        platformNames.merge(found.names) { _, new in new }
        serviceLogos.merge(found.logos) { known, _ in known }
    }

    /// Reads TMDB's details of the finished shows once, for the history filters; fails when any couldn't be read.
    public func loadDetails() async {
        guard detailsPhase.needsLoad else { return }
        detailsPhase = .loading
        let ids = history.map(\.showID).filter { details[$0] == nil }
        let read = await services.catalog.readDetails(ids: ids)
        details.merge(read.details) { _, new in new }
        detailsPhase = read.failed.isEmpty ? .loaded : .failed
    }

    public func dismissSaveError() {
        saveError = nil
    }
}

/// Rows read for the profile, or why they couldn't be.
private nonisolated struct Fetched<Row: Sendable>: Sendable {
    let rows: [Row]
    let error: String?
}

/// The profile's counts and rating chart, kept together so they're worked out at once.
private struct ProfileSummary {
    let stats: ProfileStats
    let ratings: RatingDistribution
}
