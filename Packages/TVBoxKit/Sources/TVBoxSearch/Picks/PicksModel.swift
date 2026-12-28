import Foundation
import Observation
import TVBoxData

/// Picks for You: what's popular right now on every service, ordered by what the member watches and how they've tuned it.
@MainActor
@Observable
public final class PicksModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?
    public private(set) var tuning: PicksTuning
    /// Everything ranked, before leaving out what the member has said no to since.
    private var ranked: [Pick] = []
    private var pool = PickPool()
    /// The details read for the member's shows, by id, for their genres.
    @ObservationIgnored private var details: [Int: TmdbShowDetail] = [:]
    @ObservationIgnored private var rounds = 0
    @ObservationIgnored private let services: SearchServices
    @ObservationIgnored private let library: UserLibrary
    @ObservationIgnored private let store: PicksTuningStore
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        services: SearchServices, library: UserLibrary, defaults: UserDefaults = .standard, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.services = services
        self.library = library
        self.now = now
        store = PicksTuningStore(defaults: defaults, userID: library.userID)
        tuning = store.read()
    }

    /// The picks to show: a show the member said they're not interested in leaves at once, and comes back if they undo.
    public var picks: [Pick] {
        ranked.filter { !library.dismissed.contains(showID: $0.id) }
    }

    /// Whether the shelf has a place on the page: picks to show or on the way, or a tuning that left none and can be loosened.
    public var isShown: Bool {
        guard phase == .loaded else { return hasHistory || !tuning.isUntouched }
        return !picks.isEmpty || !tuning.isUntouched
    }

    private var hasHistory: Bool {
        !library.ratings.rows.isEmpty || !library.seasonRatings.rows.isEmpty || !library.watched.summaries.isEmpty
    }

    /// The genres picks lean toward, by name, for the line under the heading: what was asked for, then what the member watches.
    public var leanings: [String] {
        let asked = genres.filter { tuning.level(of: $0.id) == .more }.map(\.id)
        let natural = pool.taste.favorites.filter { tuning.level(of: $0) == .usual }
        let names = genreNames
        return Array((asked + natural).compactMap { names[$0] }.prefix(PicksConstants.topGenres))
    }

    /// Every genre that can be tuned, the ones the member watches most first.
    public var genres: [TmdbGenre] {
        (pool.sources.genres + PickTheme.all).sorted {
            let mine = pool.taste.genres[$0.id, default: 0], other = pool.taste.genres[$1.id, default: 0]
            return mine == other ? $0.name.localizedStandardCompare($1.name) == .orderedAscending : mine > other
        }
    }

    /// The genres to tune first: the ones the member watches most, and any already tuned.
    public var mainGenres: [TmdbGenre] {
        let ranked = genres
        return ranked.prefix(PicksConstants.mainGenres)
            + ranked.dropFirst(PicksConstants.mainGenres).filter { tuning.level(of: $0.id) != .usual }
    }

    /// How much a genre counts toward the picks, from 0 to 1: what the member watches says, or all the way for more and none for less.
    public func share(of genre: TmdbGenre) -> Double {
        switch tuning.level(of: genre.id) {
        case .usual: max(pool.taste.genres[genre.id, default: 0], 0) * PicksConstants.mostUntuned
        case .more: 1
        case .less: 0
        }
    }

    /// The region's services a pick can be asked to be on.
    public var streamingServices: [TmdbProviderListItem] { pool.sources.services }

    /// The member's shows that shape the picks most, counted or not.
    public var influences: [ShowRef] {
        var everything = tuning
        everything.ignored = []
        return library.tasteSignals(tuning: everything, now: now()).filter { $0.weight > 0 && !$0.isAsked }.map(\.show)
    }

    public func counts(_ show: ShowRef) -> Bool {
        !tuning.ignored.contains(show.id)
    }

    private var genreNames: [Int: String] {
        Dictionary((pool.sources.genres + PickTheme.all).map { ($0.id, $0.name) }) { first, _ in first }
    }

    public func dismissError() {
        errorMessage = nil
    }

    /// Loads the picks once, in a task of its own, so a page that comes and goes meanwhile can't leave them half loaded.
    public func load(from sources: PickSources) async {
        guard phase.needsLoad else { return }
        phase = .loading
        await Task { await read(sources) }.value
    }

    /// Reads the member's shows and everything current that might suit them, then ranks it.
    private func read(_ sources: PickSources) async {
        await library.loadStatuses()
        await library.watched.loadSummaries()
        pool.sources = sources
        forgetMissingServices()
        guard isShown else {
            phase = .loaded
            return
        }
        pool.charted = await charted(in: sources)
        // Tuned while it was still being gathered, it's gathered again, since what the change needs wasn't asked for.
        var asked: PicksTuning
        repeat {
            asked = tuning
            await gather()
        } while asked != tuning
        phase = .loaded
    }

    /// Lets go of a chosen service that's no longer offered, which would otherwise hide shows with no way to turn it off.
    private func forgetMissingServices() {
        let offered = Set(streamingServices.map(\.providerName))
        guard !offered.isEmpty, !tuning.services.isSubset(of: offered) else { return }
        tuning.services.formIntersection(offered)
        store.save(tuning)
    }

    /// Never suggests the show again, with an undo; it's the same "not for me" the rest of the app keeps.
    public func notInterested(_ pick: Pick) async {
        let message = String(localized: "Won't Suggest \(pick.show.name) Again", bundle: .module)
        let row = ShowDismissed.draft(userID: library.userID, showID: pick.id, at: now())
        errorMessage = await library.dismissed.save(row, undoMessage: message) ? nil : library.dismissed.errorMessage
    }

    public func suggestMore(like pick: Pick) async {
        library.undo.offer(String(localized: "Suggesting More Like \(pick.show.name)", bundle: .module), reverse: takeBack(pick.show.ref))
        await retune { $0.moreLike.append(pick.show.ref) }
    }

    public func suggestLess(like pick: Pick) async {
        library.undo.offer(String(localized: "Suggesting Less Like \(pick.show.name)", bundle: .module), reverse: takeBack(pick.show.ref))
        await retune { $0.lessLike.append(pick.show.ref) }
    }

    /// Undoes only what was asked of one show, leaving anything tuned since as it is.
    private func takeBack(_ show: ShowRef) -> UndoReversal {
        { [weak self] in
            await self?.forget(show)
            return nil
        }
    }

    /// Takes back "more like this" or "less like this" for a show.
    public func forget(_ show: ShowRef) async {
        await retune { tuning in
            tuning.moreLike.removeAll { $0.id == show.id }
            tuning.lessLike.removeAll { $0.id == show.id }
        }
    }

    /// Asks for more or less of a genre, or, when that's already asked for, goes back to what the member's watching says.
    public func ask(for level: PicksTuning.Level, of genre: TmdbGenre) async {
        await retune { $0.set(genre.id, to: $0.level(of: genre.id) == level ? .usual : level) }
    }

    public func setAge(_ age: PicksTuning.Age) async {
        await retune { $0.age = age }
    }

    /// Keeps picks to a service, or stops keeping them to it.
    public func toggle(service: String) async {
        await retune { $0.services.formSymmetricDifference([service]) }
    }

    /// Counts one of the member's shows toward the picks, or stops counting it.
    public func toggle(influence show: ShowRef) async {
        await retune { $0.ignored.formSymmetricDifference([show.id]) }
    }

    public func reset() async {
        await retune { $0 = PicksTuning() }
    }

    /// Changes the tuning, keeps it, and ranks again at once, looking up only what the change newly needs.
    private func retune(_ change: (inout PicksTuning) -> Void) async {
        change(&tuning)
        store.save(tuning)
        guard phase == .loaded else { return }
        await gather()
    }
}

// MARK: - Finding shows

private extension PicksModel {
    /// Reads whatever the tuning needs that hasn't been read yet, then ranks; only the newest change's ranking lands.
    func gather() async {
        rounds += 1
        let round = rounds
        var filled = pool
        let signals = library.tasteSignals(tuning: tuning, now: now())
        let tmdb = services.tmdb
        let unread = signals.map(\.show.id).filter { details[$0] == nil }
        details.merge(await boundedResults(for: unread) { try? await tmdb.showDetail(id: $0) }) { _, new in new }
        filled.taste = PickTaste(signals: signals, details: details)
        let seeds = filled.taste.seeds.map(\.show.id).filter { filled.recommended[$0] == nil }
        async let recommended = boundedResults(for: seeds) { try? await tmdb.recommendations(showID: $0) }
        let requests = requests(for: filled.taste).filter { filled.found[$0] == nil }
        let finder = finder
        let kept = filled.sources.services.map(\.providerName)
        async let found = boundedResults(for: requests) { await finder.shows(for: $0, on: kept) }
        filled.recommended.merge(await recommended) { _, new in new }
        filled.found.merge(await found) { _, new in new }
        guard round == rounds else { return }
        pool = filled
        ranked = PickRanking(taste: filled.taste, tuning: tuning, names: genreNames, tracked: library.trackedShowIDs, now: now())
            .picks(from: filled.candidates())
    }

    private var finder: WordsFinder {
        WordsFinder(
            tmdb: services.tmdb, providers: pool.sources.services, region: services.region,
            year: Calendar.localGregorian.component(.year, from: now())
        )
    }

    /// New shows in the member's favorite genres, and whatever each tuned genre, theme, and service needs.
    private func requests(for taste: PickTaste) -> [PickRequest] {
        let favorites = Array(taste.favorites.prefix(PicksConstants.topGenres)).sorted()
        var requests: [PickRequest] = []
        if !favorites.isEmpty { requests.append(PickRequest(among: favorites)) }
        requests += tuning.more.sorted().map { PickRequest(kind: $0) }
        // Knowing which shows are horror takes asking; TMDB says so for its own genres on every show.
        requests += tuning.less.filter { $0 < 0 }.sorted().map { PickRequest(kind: $0) }
        requests += tuning.services.sorted().map { PickRequest(service: $0, among: favorites) }
        guard tuning.age == .any else { return requests }
        return requests + requests.map { request in
            var older = request
            older.recentOnly = false
            return older
        }
    }

    /// Reads each service's Top 10 and arrivals from TMDB, taking what trending already has as it is.
    private func charted(in sources: PickSources) async -> [Int: TmdbShowSummary] {
        let trending = Dictionary(sources.trending.map { ($0.id, $0) }) { first, _ in first }
        var seen = Set<Int>()
        let ids = sources.charts.flatMap { $0.top + $0.arriving.prefix(PicksConstants.arrivals) }.map(\.tmdbID)
            .filter { seen.insert($0).inserted && trending[$0] == nil }
        let tmdb = services.tmdb
        let read = await boundedResults(for: ids, width: PicksConstants.chartReads) { try? await TmdbShowSummary(tmdb.showDetail(id: $0)) }
        return trending.merging(read) { known, _ in known }
    }
}

nonisolated extension WordsFinder {
    /// The shows one of the picks' questions finds: on the service asked for, or on any of the region's.
    func shows(for request: PickRequest, on services: [String]) async -> [TmdbShowSummary]? {
        var query = ShowQuery()
        if let kind = request.kind {
            if let theme = PickTheme.keywords[kind] {
                let ids = await keywords(for: theme)
                guard !ids.isEmpty else { return [] }
                query.keywordGroups = [ids]
            } else {
                query.genreIDs = [kind]
            }
        }
        query.anyGenreIDs = request.among
        let names = request.service.map { [$0] } ?? services
        query.providerIDs = providers.filter { names.contains($0.providerName) }.map(\.providerID)
        query.region = region
        if request.recentOnly {
            query.firstYear = year - PicksConstants.yearsBack
            query.fewestVotes = ShowQuery.votesWhenNew
        }
        return try? await tmdb.discoverShows(matching: query)
    }
}
