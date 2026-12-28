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
    public internal(set) var seasonDetails: [Int: TmdbSeasonDetail] = [:] {
        didSet { correctAirDates(in: seasonDetails.filter { oldValue[$0.key] != $0.value }) }
    }
    /// Why each season that didn't load didn't, by its number.
    var seasonErrors: [Int: String] = [:]
    /// What the critics' sites make of it, filling in as each service answers.
    public internal(set) var externalRatings: ExternalRatings?
    /// Whether Trakt has answered once, or the scores were known already, so a missing score means there is none.
    public internal(set) var scoresRead = false
    /// The show's name as its title art draws it.
    public internal(set) var logo: TmdbLogo?
    public private(set) var correctedAirDates: [EpisodeKey: String] = [:]
    /// TVmaze's dates for the show, which each season's are corrected from.
    @ObservationIgnored var schedule = EpisodeSchedule(days: [:]) {
        didSet { correctAirDates(in: seasonDetails) }
    }
    public internal(set) var provider: ResolvedProvider?
    public internal(set) var streamingOverride: StreamingOverride?
    /// The ways to open the show in a streaming app that comes with a subscription or is free, empty until they load.
    public internal(set) var watchLinks: [WatchLink] = []
    /// Whether the service, and the links that open it, have come back once, so the page can hold their place until then.
    var providerRead = false
    var linksRead = false
    /// Every service in the region, by name, or nil until they load.
    public internal(set) var providerChoices: [ProviderChoice]?
    /// The few of them most people have, to pick from first.
    public internal(set) var popularChoices: [ProviderChoice] = []
    /// The ratings of the show and its seasons the server let the member see, as last read; the member's own come from their library.
    public internal(set) var groupRatings: GroupRatings
    public internal(set) var errorMessage: String?
    /// Counts saved episode marks, so a haptic confirms the member's own marks and not the page loading.
    public internal(set) var savedMarks = 0
    /// Counts saved watchlist and Now Watching changes, for the same reason.
    public internal(set) var savedToggles = 0
    /// True while Mark All Watched reads the seasons and saves, so it can't start twice.
    public internal(set) var isMarkingAll = false
    @ObservationIgnored private var derivation: WatchedDerivation?
    @ObservationIgnored var hasLoaded = false
    /// Episodes the member chose to see despite Hide Spoilers, while the page is open.
    public internal(set) var revealedEpisodes: Set<EpisodeKey> = []
    /// Why part of the page (your progress, friends' ratings, or a hand-picked streamer) didn't load while the rest did.
    public internal(set) var partError: String?
    /// Why the member's lists, or which of them hold this show, didn't load, so the list picker doesn't guess.
    public internal(set) var listsError: String?
    public internal(set) var providerChoicesError: String?

    @ObservationIgnored let user: AppUser
    @ObservationIgnored let library: UserLibrary
    @ObservationIgnored let services: ShowDetailServices
    @ObservationIgnored let logger = Logger(subsystem: ShowDetailConstants.subsystem, category: ShowDetailConstants.logCategory)

    /// Starts complete when the show was already read this session, so the page opens finished; loading then refreshes it in place.
    public init(showID: Int, user: AppUser, library: UserLibrary, services: ShowDetailServices, provider: ResolvedProvider? = nil) {
        self.showID = showID
        self.user = user
        self.library = library
        self.services = services
        self.provider = provider
        providerRead = provider != nil
        show = services.catalog.knownShow(id: showID)
        logo = services.catalog.knownLogo(showID: showID)
        let scores = services.scores.known(showID: showID)
        externalRatings = scores
        scoresRead = scores != nil
        groupRatings = services.groupRatings.known(showID: showID) ?? GroupRatings()
        guard show != nil, library.watched.isLoaded(showID: showID) else { return }
        openSeason()
        phase = .loaded
    }

    /// Picks the season the page opens on, with its episodes if they were read this session.
    func openSeason() {
        guard selectedSeason == nil, let opening = progress?.currentSeasonNumber ?? realSeasons.first?.seasonNumber else { return }
        selectedSeason = opening
        seasonDetails[opening] = services.catalog.knownSeason(showID: showID, seasonNumber: opening)
    }

    /// The seasons the app shows, without specials or empty seasons, in order.
    public var realSeasons: [TmdbSeasonSummary] {
        show?.trackedSeasons ?? []
    }

    public var selectedSeasonDetail: TmdbSeasonDetail? {
        selectedSeason.flatMap { seasonDetails[$0] }
    }

    /// Why the season on screen didn't load.
    public var seasonError: String? {
        selectedSeason.flatMap { seasonErrors[$0] }
    }

    public var watchedKeys: Set<EpisodeKey> {
        derived.keys
    }

    public var progress: SeasonProgress? {
        derived.progress
    }

    /// The watched keys and progress, worked out once per change to the watched episodes or the seasons rather than on every read.
    private var derived: WatchedDerivation {
        let revision = library.watched.revision
        let seasons = realSeasons
        if let cached = derivation, cached.revision == revision, cached.seasons == seasons { return cached }
        let episodes = library.watched.episodes(forShow: showID)
        let progress = SeasonProgressCalculator.compute(
            seasons: seasons,
            watchedBySeason: SeasonProgressCalculator.countWatchedBySeason(episodes)
        )
        let fresh = WatchedDerivation(revision: revision, seasons: seasons, keys: Set(episodes.map(\.key)), progress: progress)
        derivation = fresh
        return fresh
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

    /// The seasons the member has rated, by number.
    public var seasonRatings: [Int: SeasonRating] {
        library.seasonRatings.seasons(ofShow: showID)
    }

    /// The average of the member and the friends who rated the show, or any of its seasons.
    public var groupRating: GroupRating? {
        GroupRating(memberRatings())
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

    private func correctAirDates(in seasons: [Int: TmdbSeasonDetail]) {
        for season in seasons.values {
            correctedAirDates.merge(schedule.days(for: season.episodes)) { _, new in new }
        }
    }

    /// True once an episode has aired, or when nobody knows when it airs.
    public func hasAired(_ episode: TmdbEpisode) -> Bool {
        guard let airDate = airDate(of: episode) else { return true }
        return !AirDates.isFuture(airDate, now: services.now())
    }

    public func isOnList(_ listID: UUID) -> Bool {
        library.lists.isMember(showID: showID, ofList: listID)
    }

    public func dismissError() {
        errorMessage = nil
    }
}

/// What a show page works out from the watched episodes, with the revision and seasons it was worked out for.
private nonisolated struct WatchedDerivation: Sendable {
    let revision: Int
    let seasons: [TmdbSeasonSummary]
    let keys: Set<EpisodeKey>
    let progress: SeasonProgress?
}
