import Foundation
import Observation
import os
import TVBoxCore
import TVBoxData

/// Everything Show Detail shows about one show and the member's progress with it, and every change they can make there.
@MainActor
@Observable
public final class ShowDetailModel {
    public let showID: Int
    public internal(set) var show: TmdbShowDetail?
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var loadError: String?
    public internal(set) var selectedSeason: Int?
    public internal(set) var seasonDetails: [Int: TmdbSeasonDetail] = [:]
    public internal(set) var seasonError: String?
    public internal(set) var externalRatings: ExternalRatings?
    public internal(set) var correctedAirDates: [EpisodeKey: String] = [:]
    public internal(set) var provider: ResolvedProvider?
    public internal(set) var streamingOverride: StreamingOverride?
    public internal(set) var providerChoices: [ProviderChoice] = []
    public internal(set) var groupRatings: [WithUser<ShowRating>] = []
    public internal(set) var seasonRatings: [Int: SeasonRating] = [:]
    /// The rest of the group's season ratings, for each season's average and who rated what.
    public internal(set) var groupSeasonRatings: [WithUser<SeasonRating>] = []
    public internal(set) var errorMessage: String?
    /// Why part of the page (your progress, the group's ratings, or a hand-picked streamer) didn't load while the rest did.
    public internal(set) var partError: String?
    /// Why the member's lists, or which of them hold this show, didn't load, so the list picker doesn't guess.
    public internal(set) var listsError: String?
    public internal(set) var providerChoicesError: String?

    @ObservationIgnored let user: AppUser
    @ObservationIgnored let library: UserLibrary
    @ObservationIgnored let services: ShowDetailServices
    @ObservationIgnored let logger = Logger(subsystem: ShowDetailConstants.subsystem, category: ShowDetailConstants.logCategory)

    public init(showID: Int, user: AppUser, library: UserLibrary, services: ShowDetailServices) {
        self.showID = showID
        self.user = user
        self.library = library
        self.services = services
    }

    /// The seasons the app shows, without specials or empty seasons, in order.
    public var realSeasons: [TmdbSeasonSummary] {
        show?.trackedSeasons ?? []
    }

    public var selectedSeasonDetail: TmdbSeasonDetail? {
        selectedSeason.flatMap { seasonDetails[$0] }
    }

    public var watchedKeys: Set<EpisodeKey> {
        library.watched.watchedKeys(forShow: showID)
    }

    public var progress: SeasonProgress? {
        let watchedBySeason = SeasonProgressCalculator.countWatchedBySeason(library.watched.episodes(forShow: showID))
        return SeasonProgressCalculator.compute(seasons: realSeasons, watchedBySeason: watchedBySeason)
    }

    public var tracking: ShowTracking {
        ShowTracking(
            totalEpisodes: show?.numberOfEpisodes,
            watchedCount: watchedKeys.count { $0.season > DataLimits.specialsSeason },
            isStarted: library.started.contains(showID: showID),
            isDismissed: library.dismissed.contains(showID: showID),
            isDropped: library.dropped.contains(showID: showID)
        )
    }

    public var myRating: Double? {
        library.ratings.row(forShow: showID)?.rating
    }

    public var groupRating: GroupRating? {
        GroupRating.combining(groupRatings, mine: myRating, userID: user.id, rating: \.rating, owner: \.userID)
    }

    public var isOnWatchlist: Bool {
        library.watchlist.contains(showID: showID)
    }

    public var rewatches: [ShowRewatch] {
        library.rewatches.rewatches.filter { $0.showID == showID }
    }

    public var lists: [ShowListSummary] {
        library.lists.lists
    }

    /// The show's page in the web app, for sharing.
    public var shareURL: URL? {
        WebLink.show(showID)
    }

    /// The air date the app trusts for an episode: TVmaze's correction when there is one, else TMDB's.
    public func airDate(of episode: TmdbEpisode) -> String? {
        AirDates.effective(for: episode, corrected: correctedAirDates)
    }

    /// True once an episode has aired, or when nobody knows when it airs.
    public func hasAired(_ episode: TmdbEpisode) -> Bool {
        guard let airDate = airDate(of: episode) else { return true }
        return !AirDates.isFuture(airDate, now: services.now())
    }

    public func isOnList(_ listID: UUID) -> Bool {
        library.lists.membership.contains(listID)
    }

    public func dismissError() {
        errorMessage = nil
    }

    /// Loads the show, then the member's progress, the opening season, and everything around it at once.
    public func load() async {
        phase = .loading
        loadError = nil
        do {
            show = try await services.catalog.showDetail(id: showID)
        } catch {
            loadError = DataError.message(for: error)
            phase = .failed
            return
        }
        partError = nil
        await loadProgress()
        phase = .loaded
        let opening = progress?.currentSeasonNumber ?? realSeasons.first?.seasonNumber
        selectedSeason = opening
        await withDiscardingTaskGroup { group in
            if let opening { group.addTask { await self.loadSeason(opening) } }
            group.addTask { await self.loadStatuses() }
            group.addTask { await self.loadScores() }
            group.addTask { await self.loadStreaming() }
            group.addTask { await self.loadRatings() }
            group.addTask { await self.loadLists() }
            group.addTask { await self.syncSeasonSplits() }
        }
    }

    /// Loads again whatever part of the page failed, leaving what already loaded alone.
    public func retryParts() async {
        partError = nil
        await withDiscardingTaskGroup { group in
            group.addTask { await self.loadProgress() }
            group.addTask { await self.loadRatings() }
            group.addTask { await self.loadStreaming() }
        }
    }

    /// The member's watched episodes for this show, kept when another screen already loaded them.
    func loadProgress() async {
        guard library.watched.phase(forShow: showID) != .loaded else { return }
        await library.watched.load(showID: showID)
        if library.watched.phase(forShow: showID) == .failed {
            notePartFailure(library.watched.errorMessage)
        }
    }

    /// Keeps the first part failure's message, since one retry reloads them all.
    func notePartFailure(_ message: String?) {
        guard partError == nil, !Task.isCancelled else { return }
        partError = message ?? String(localized: "Some of this show didn't load.", bundle: .module)
    }

    /// Shows a season, loading its episodes the first time.
    public func selectSeason(_ number: Int) async {
        selectedSeason = number
        guard seasonDetails[number] == nil else { return }
        await loadSeason(number)
    }

    func loadSeason(_ number: Int) async {
        seasonError = nil
        do {
            seasonDetails[number] = try await services.catalog.seasonDetail(showID: showID, seasonNumber: number)
        } catch {
            seasonError = DataError.message(for: error)
        }
    }

    /// Records season splits TVmaze shows but the group hasn't yet, then reopens the show in the streamer's new numbering.
    func syncSeasonSplits() async {
        do {
            guard try await services.catalog.syncSeasonSplits(showID: showID) else { return }
            show = try await services.catalog.showDetail(id: showID)
            seasonDetails = [:]
            await library.watched.load(showID: showID)
            let opening = progress?.currentSeasonNumber ?? realSeasons.first?.seasonNumber
            selectedSeason = opening
            if let opening { await loadSeason(opening) }
        } catch {
            logger.error("Season splits failed to sync: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func loadStatuses() async {
        await library.loadStatuses()
    }

    private func loadScores() async {
        let imdbID = show?.externalIDs?.imdbID
        async let ratings = services.omdb.externalRatings(imdbID: imdbID)
        async let corrected = services.tvmaze.correctedAirDates(imdbID: imdbID)
        externalRatings = await ratings
        correctedAirDates = await corrected
    }

    private func loadRatings() async {
        do {
            async let group = services.showRatings.fetchForShow(showID: showID)
            async let seasons = services.seasonRatings.fetchForShow(showID: showID)
            groupRatings = try await group
            let everyone = try await seasons
            let mine = everyone.map(\.row).filter { $0.userID == user.id }
            seasonRatings = Dictionary(mine.map { ($0.seasonNumber, $0) }) { first, _ in first }
            groupSeasonRatings = everyone.filter { $0.row.userID != user.id }
        } catch {
            logger.error("Show ratings failed to load: \(error.localizedDescription, privacy: .public)")
            notePartFailure(DataError.message(for: error))
        }
    }

    /// The member's lists and which of them already hold this show.
    public func loadLists() async {
        listsError = nil
        if library.lists.phase.needsLoad { await library.lists.load() }
        guard library.lists.phase != .failed else {
            listsError = library.lists.errorMessage
            return
        }
        await library.lists.loadMembership(showID: showID)
        listsError = library.lists.errorMessage
    }

    /// Shows a failed change's message, if the change failed.
    func report(_ succeeded: Bool, _ message: String?) {
        guard !succeeded else { return }
        errorMessage = message ?? String(localized: "That didn't save. Try again.", bundle: .module)
    }
}
