import Foundation
import os

/// TMDB shows and seasons in the numbering the app shows and stores: the streamer's, with any season splits applied.
public nonisolated final class ShowCatalog: Sendable {
    private let tmdb: any TmdbService
    private let tvmaze: any TvmazeService
    private let splitBackend: any SeasonSplitBackend
    private let now: @Sendable () -> Date
    private let cachedSplits = OSAllocatedUnfairLock(initialState: [Int: CachedSplits]())
    /// What was read this session, so a page opened from a screen that already knows the show is complete from its first frame.
    private let read = OSAllocatedUnfairLock(initialState: CatalogMemory())
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public init(
        tmdb: any TmdbService,
        tvmaze: any TvmazeService,
        splits: any SeasonSplitBackend,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.tmdb = tmdb
        self.tvmaze = tvmaze
        self.splitBackend = splits
        self.now = now
    }

    /// A show's recorded splits, kept for a few minutes.
    public func splits(showID: Int) async throws -> [SeasonSplit] {
        if let kept = cached(showID) { return kept }
        let fetched = try await splitBackend.fetch(showID: showID)
        remember([showID: fetched])
        return fetched
    }

    /// Reads the splits of every show not already kept in one request; on failure each show is read on its own later.
    public func prefetchSplits(showIDs: [Int]) async {
        let missing = Array(Set(showIDs).filter { cached($0) == nil })
        guard !missing.isEmpty else { return }
        do {
            let fetched = try await splitBackend.fetch(showIDs: missing)
            remember(Dictionary(uniqueKeysWithValues: missing.map { ($0, fetched[$0] ?? []) }))
        } catch {
            logger.error("Season split prefetch failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// A show with its seasons numbered the way the app shows them.
    public func showDetail(id: Int) async throws -> TmdbShowDetail {
        async let show = tmdb.showDetail(id: id)
        async let splits = self.splits(showID: id)
        let detail = try await SeasonSplits.split(show, using: splits)
        read.withLock { $0.shows[id] = detail }
        return detail
    }

    /// Many shows at once; a show that fails to load is left out.
    public func showDetails(ids: [Int]) async -> [Int: TmdbShowDetail] {
        await readDetails(ids: ids).details
    }

    /// Many shows at once, with the ones that failed to load for a reason other than TMDB not knowing them.
    public func readDetails(ids: [Int]) async -> ShowDetailsRead {
        await prefetchSplits(showIDs: ids)
        let outcomes = await boundedResults(for: Array(Set(ids))) { id -> DetailOutcome? in
            do {
                return .found(try await self.showDetail(id: id))
            } catch DataError.notFound {
                return .unknown
            } catch {
                return .failed
            }
        }
        var read = ShowDetailsRead()
        for (id, outcome) in outcomes {
            switch outcome {
            case .found(let detail): read.details[id] = detail
            case .failed: read.failed.insert(id)
            case .unknown: break
            }
        }
        return read
    }

    /// One season's episodes in the app's numbering, cut from TMDB's season when the streamer splits it.
    public func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail {
        let splits = try await self.splits(showID: showID)
        let location = SeasonSplits.part(forDisplaySeason: seasonNumber, splits: splits)
        let detail = try await tmdb.seasonDetail(showID: showID, seasonNumber: location.tmdbSeason)
        let season = SeasonSplits.split(detail, using: splits, displaySeason: seasonNumber)
        read.withLock { $0.seasons[showID, default: [:]][seasonNumber] = season }
        return season
    }

    /// The show's name as its title art draws it; nil when there's none or it can't be read.
    public func titleLogo(showID: Int) async -> TmdbLogo? {
        if let known = knownLogo(showID: showID) { return known }
        guard let logo = try? await tmdb.titleLogo(showID: showID) else { return nil }
        read.withLock { $0.logos[showID] = logo }
        return logo
    }

    /// The show, if it was read this session.
    public func knownShow(id: Int) -> TmdbShowDetail? {
        read.withLock { $0.shows[id] }
    }

    /// The season's episodes, if they were read this session.
    public func knownSeason(showID: Int, seasonNumber: Int) -> TmdbSeasonDetail? {
        read.withLock { $0.seasons[showID]?[seasonNumber] }
    }

    /// The show's title art, if it was read this session.
    public func knownLogo(showID: Int) -> TmdbLogo? {
        read.withLock { $0.logos[showID] }
    }

    /// Records splits TVmaze shows that aren't recorded yet, which renumbers everyone's watches; true when something changed.
    public func syncSeasonSplits(showID: Int) async throws -> Bool {
        let show = try await tmdb.showDetail(id: showID)
        guard let sizes = await tvmaze.seasonSizes(imdbID: show.externalIDs?.imdbID) else { return false }
        let known = Set(try await self.splits(showID: showID).map(\.tmdbSeason))
        let found = SeasonSplits.detect(tmdbSeasons: show.seasons, streamerSeasonSizes: sizes)
            .filter { !known.contains($0.tmdbSeason) }
        guard !found.isEmpty else { return false }
        defer { forget(showID) }
        try await splitBackend.record(showID: showID, splits: found)
        return true
    }

    private func cached(_ showID: Int) -> [SeasonSplit]? {
        let current = now()
        return cachedSplits.withLock { entries in
            guard let entry = entries[showID] else { return nil }
            guard current.timeIntervalSince(entry.storedAt) < DataLimits.seasonSplitCacheSeconds else {
                entries[showID] = nil
                return nil
            }
            return entry.splits
        }
    }

    private func remember(_ splitsByShow: [Int: [SeasonSplit]]) {
        let storedAt = now()
        cachedSplits.withLock { entries in
            for (showID, splits) in splitsByShow { entries[showID] = CachedSplits(splits: splits, storedAt: storedAt) }
        }
    }

    private func forget(_ showID: Int) {
        read.withLock { memory in
            memory.shows[showID] = nil
            memory.seasons[showID] = nil
        }
        cachedSplits.withLock { $0[showID] = nil }
    }
}

/// Shows, seasons, and title art read this session, by show.
private nonisolated struct CatalogMemory: Sendable {
    var shows: [Int: TmdbShowDetail] = [:]
    var seasons: [Int: [Int: TmdbSeasonDetail]] = [:]
    var logos: [Int: TmdbLogo] = [:]
}

private nonisolated struct CachedSplits: Sendable {
    let splits: [SeasonSplit]
    let storedAt: Date
}

/// Shows' details read together, and which couldn't be read this time.
public nonisolated struct ShowDetailsRead: Sendable {
    public var details: [Int: TmdbShowDetail] = [:]
    public var failed: Set<Int> = []
}

/// How reading one show's details went.
private nonisolated enum DetailOutcome: Sendable {
    case found(TmdbShowDetail)
    case unknown
    case failed
}
