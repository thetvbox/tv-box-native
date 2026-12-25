import Foundation
import Observation
import TVBoxData
import TVBoxRecap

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
    private(set) var details: [Int: TmdbShowDetail] = [:]
    @ObservationIgnored private var datedWatched: [EpisodeWatched] = []
    @ObservationIgnored private var undatedRows: [UndatedShowWatchSummary] = []
    @ObservationIgnored private var refreshedAt: Date?
    @ObservationIgnored private var historyCache: (revisions: [Int], shows: [ShowActivity])?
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
        let known = Set(rated.rows.map(\.showID))
        return ShowActivityFilters.sortHistory(history.filter { !known.contains($0.showID) }, by: .finished)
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
    public func watchTime(now: Date = .now) -> WatchTimeBreakdown {
        let calendar = Calendar.localGregorian
        let year = calendar.component(.year, from: now)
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
        let revisions = [
            library.ratings.revision, library.seasonRatings.revision, library.watched.totalsRevision, library.started.revision
        ]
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

    /// The latest year with dated activity, which Year in Review opens on; nil before anything dated is tracked.
    public var latestActiveYear: Int? {
        // The diary is newest first, so its first entry has the latest date.
        diary.first?.at.map { Calendar.localGregorian.component(.year, from: $0) }
    }

    /// Year in Review over the rows the profile has already read, so it opens at once, on the latest year or the one given.
    public func yearInReview(opening year: Int? = nil) -> RecapModel {
        let source = RecapSource(
            ratings: library.ratings.rows,
            summaries: library.watched.summaries,
            watched: datedWatched,
            rewatches: library.rewatches.rewatches
        )
        let recap = RecapModel(source: source)
        if let year { recap.select(year) }
        return recap
    }

    public var watchlist: [WatchlistItem] { library.watchlist.rows }
    public var dropped: [ShowDropped] { library.dropped.rows }
    public var lists: [ShowListSummary] { library.lists.lists }
    public var followingCount: Int { library.follows.following.count }
    public var followerCount: Int { library.follows.followers.count }
    public var followingIDs: [UUID] { library.follows.following.map(\.followedID) }
    public var followerIDs: [UUID] { library.follows.followers.map(\.followerID) }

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
        await refresh()
    }

    /// The library's rows and the diary's, to keep for the next launch.
    public var snapshot: LibrarySnapshot {
        var kept = library.snapshot
        kept.dated = datedWatched
        kept.undated = undatedRows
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
        diaryRevision += 1
        diary = DiaryBuilder.entries(ratings: library.ratings.rows, watched: kept.dated, rewatches: library.rewatches.rewatches)
        undatedDiary = DiaryBuilder.undatedEntries(kept.undated)
    }

    /// Reads a profile already on screen again in place when it was last read a while ago, so going back to it is instant and current.
    public func refreshIfStale(now: Date = .now) async {
        guard phase == .loaded, let refreshedAt, now.timeIntervalSince(refreshedAt) > ProfileConstants.staleAfterSeconds else { return }
        await refresh()
    }

    /// Reads the profile again; pull to refresh lands here.
    public func refresh() async {
        loadError = nil
        let userID = library.userID
        let watched = services.watched
        async let diaryRows = Self.read { try await watched.fetchRecent(userID: userID, datedOnly: true) }
        async let undatedRead = Self.read { try await watched.fetchUndatedSummaries(userID: userID) }
        await withDiscardingTaskGroup { group in
            group.addTask { await self.library.reloadStatuses() }
            group.addTask { await self.library.watched.loadSummaries() }
            group.addTask { await self.library.lists.load() }
            group.addTask { await self.library.follows.load() }
        }
        let (dated, undated) = await (diaryRows, undatedRead)
        if let message = baseLoadError ?? dated.error ?? undated.error {
            loadError = message
            phase.fail()
            return
        }
        datedWatched = dated.rows
        undatedRows = undated.rows
        diaryRevision += 1
        diary = DiaryBuilder.entries(ratings: library.ratings.rows, watched: dated.rows, rewatches: library.rewatches.rewatches)
        undatedDiary = DiaryBuilder.undatedEntries(undated.rows)
        phase = .loaded
        refreshedAt = .now
        if detailsPhase == .loaded { detailsPhase = .idle }
        await loadProviders()
    }

    private var baseLoadError: String? {
        let stores: [(LoadPhase, String?)] = [
            (library.ratings.phase, library.ratings.errorMessage),
            (library.watched.summariesPhase, library.watched.errorMessage),
            (library.watchlist.phase, library.watchlist.errorMessage),
            (library.started.phase, library.started.errorMessage),
            (library.dropped.phase, library.dropped.errorMessage),
            (library.follows.phase, library.follows.errorMessage),
            (library.rewatches.phase, library.rewatches.errorMessage),
            (library.lists.phase, library.lists.errorMessage)
        ]
        guard let failed = stores.first(where: { $0.0 == .failed }) else { return nil }
        return failed.1 ?? DataError.message(for: DataError.unreadableResponse)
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
