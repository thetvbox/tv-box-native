import Foundation
import Observation

/// The episodes a user has watched, by show, with optimistic marking and unmarking.
@MainActor
@Observable
public final class WatchedStore {
    public private(set) var episodesByShow: [Int: [EpisodeWatched]] = [:]
    /// Goes up whenever any show's watched episodes change, so a screen can reuse what it worked out until then.
    public private(set) var revision = 0
    /// Goes up only when a show's watch totals change, and not when episodes that add up to the same ones are read.
    public private(set) var totalsRevision = 0
    public private(set) var phaseByShow: [Int: LoadPhase] = [:]
    public private(set) var errorMessage: String?
    public private(set) var summariesPhase: LoadPhase = .idle
    @ObservationIgnored private var changes = LocalChanges<Int>()
    private var fetchedSummaries: [ShowWatchSummary] = [] {
        didSet {
            fetchedByShow = Dictionary(fetchedSummaries.map { ($0.showID, $0) }) { first, _ in first }
            totalsRevision &+= 1
        }
    }
    @ObservationIgnored private var fetchedByShow: [Int: ShowWatchSummary] = [:]
    /// The totals as last added up, kept until one changes.
    @ObservationIgnored private var summariesCache: (revision: Int, rows: [ShowWatchSummary])?

    public let undo: UndoSlot

    private let backend: any WatchedBackend
    private let userID: UUID

    public init(backend: any WatchedBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func episodes(forShow showID: Int) -> [EpisodeWatched] {
        episodesByShow[showID] ?? []
    }

    /// True once the show's episodes have been read, even while they're being read again.
    public func isLoaded(showID: Int) -> Bool {
        episodesByShow[showID] != nil
    }

    public func phase(forShow showID: Int) -> LoadPhase {
        phaseByShow[showID] ?? .idle
    }

    /// Whether the member has watched any of a show, from its episodes where they're loaded, else the server's totals.
    public func hasStarted(showID: Int) -> Bool {
        episodesByShow[showID].map { !$0.isEmpty } ?? (fetchedByShow[showID] != nil)
    }

    public func watchedKeys(forShow showID: Int) -> Set<EpisodeKey> {
        Set(episodes(forShow: showID).map(\.key))
    }

    /// Every show's watch totals: worked out from the episodes loaded here where a show has them, else the server's rollup.
    public var summaries: [ShowWatchSummary] {
        let revision = totalsRevision
        if let cached = summariesCache, cached.revision == revision { return cached.rows }
        let local = episodesByShow.values.compactMap { ShowWatchSummary(episodes: $0) }
        let rows = local + fetchedSummaries.filter { episodesByShow[$0.showID] == nil }
        summariesCache = (revision, rows)
        return rows
    }

    /// Puts shows' episodes in place together, so a screen reading several redraws once.
    private func place(_ fresh: [Int: [EpisodeWatched]]) {
        guard !fresh.isEmpty else { return }
        let changesTotals = fresh.contains { showID, episodes in
            let known = episodesByShow[showID].map(ShowWatchSummary.init(episodes:)) ?? fetchedByShow[showID]
            return ShowWatchSummary(episodes: episodes) != known
        }
        episodesByShow.merge(fresh) { _, new in new }
        revision &+= 1
        if changesTotals { totalsRevision &+= 1 }
    }

    /// The server's per-show totals as last read, to keep for next time.
    var keptSummaries: [ShowWatchSummary] {
        fetchedSummaries
    }

    /// Shows watch totals kept from last time before any are read; the next read replaces them.
    func restoreSummaries(_ kept: [ShowWatchSummary]) {
        guard summariesPhase == .idle else { return }
        fetchedSummaries = kept
        summariesPhase = .loaded
    }

    /// Reads the server's per-show watch totals.
    public func loadSummaries() async {
        let before = summariesPhase
        summariesPhase = .loading
        do {
            let fresh = try await backend.fetchShowSummaries(userID: userID)
            if fresh != fetchedSummaries { fetchedSummaries = fresh }
            summariesPhase = .loaded
        } catch where DataError.isCancellation(error) {
            summariesPhase.cancelRead(startedFrom: before)
        } catch {
            errorMessage = DataError.message(for: error)
            summariesPhase = .failed
        }
    }

    public func load(showID: Int) async {
        let before = phase(forShow: showID)
        phaseByShow[showID] = .loading
        errorMessage = nil
        let earlier = changes
        do {
            let fetched = try await backend.fetch(userID: userID, showID: showID)
            if !changes.overlap(showID, since: earlier) { place([showID: fetched]) }
            phaseByShow[showID] = .loaded
        } catch where DataError.isCancellation(error) {
            phaseByShow[showID, default: .idle].cancelRead(startedFrom: before)
        } catch {
            errorMessage = DataError.message(for: error)
            phaseByShow[showID] = .failed
        }
    }

    /// Reads several shows' episodes together and shows them all at once.
    public func load(showIDs: [Int]) async {
        guard !showIDs.isEmpty else { return }
        let before = phaseByShow
        let earlier = changes
        phaseByShow.merge(showIDs.map { ($0, .loading) }) { _, new in new }
        errorMessage = nil
        do {
            let byShow = Dictionary(grouping: try await backend.fetch(userID: userID, showIDs: showIDs), by: \.showID)
            let unchanged = showIDs.filter { !changes.overlap($0, since: earlier) }
            place(Dictionary(unchanged.map { ($0, byShow[$0] ?? []) }) { first, _ in first })
            phaseByShow.merge(showIDs.map { ($0, .loaded) }) { _, new in new }
        } catch where DataError.isCancellation(error) {
            for id in showIDs { phaseByShow[id, default: .idle].cancelRead(startedFrom: before[id] ?? .idle) }
        } catch {
            errorMessage = DataError.message(for: error)
            phaseByShow.merge(showIDs.map { ($0, .failed) }) { _, new in new }
        }
    }

    /// Marks episodes watched; `undoMessage` offers to put things back as they were.
    @discardableResult
    public func mark(
        show: ShowRef,
        totalEpisodes: Int?,
        episodes: [EpisodeInfo],
        at date: Date,
        dateUnknown: Bool = false,
        undoMessage: String? = nil
    ) async -> Bool {
        guard await ensureLoaded(showID: show.id) else { return false }
        let drafts = episodes.map {
            EpisodeWatched.draft(userID: userID, show: show, totalEpisodes: totalEpisodes, episode: $0, at: date, dateUnknown: dateUnknown)
        }
        let existing = byKey(self.episodes(forShow: show.id))
        let overwritten = drafts.compactMap { existing[$0.key] }
        let added = drafts.map(\.key).filter { existing[$0] == nil }
        let succeeded = await apply(showID: show.id, upserts: drafts, deletes: [])
        if succeeded, let undoMessage {
            undo.offer(undoMessage, reverse: { [weak self] in
                guard let self else { return nil }
                return await apply(showID: show.id, upserts: overwritten, deletes: added) ? nil : errorMessage
            })
        }
        return succeeded
    }

    /// Unmarks episodes; `undoMessage` offers to mark them again.
    @discardableResult
    public func unmark(showID: Int, keys: [EpisodeKey], undoMessage: String? = nil) async -> Bool {
        guard await ensureLoaded(showID: showID) else { return false }
        let wanted = Set(keys)
        let removed = episodes(forShow: showID).filter { wanted.contains($0.key) }
        guard !removed.isEmpty else { return true }
        let succeeded = await apply(showID: showID, upserts: [], deletes: removed.map(\.key))
        if succeeded, let undoMessage {
            undo.offer(undoMessage, reverse: { [weak self] in
                guard let self else { return nil }
                return await apply(showID: showID, upserts: removed, deletes: []) ? nil : errorMessage
            })
        }
        return succeeded
    }

    /// Changes are worked out against the saved rows, so a show nobody has loaded yet is loaded first.
    private func ensureLoaded(showID: Int) async -> Bool {
        if episodesByShow[showID] == nil { await load(showID: showID) }
        return episodesByShow[showID] != nil
    }

    private func byKey(_ rows: [EpisodeWatched]) -> [EpisodeKey: EpisodeWatched] {
        rows.reduce(into: [:]) { $0[$1.key] = $1 }
    }

    /// Applies both kinds of change locally at once, then saves them, putting back only the affected episodes on failure.
    @discardableResult
    func apply(showID: Int, upserts: [EpisodeWatched], deletes: [EpisodeKey]) async -> Bool {
        let affected = Set(deletes).union(upserts.map(\.key))
        let previous = episodes(forShow: showID).filter { affected.contains($0.key) }
        errorMessage = nil
        changes.begin(showID)
        defer { changes.end(showID) }
        place([showID: upserts + episodes(forShow: showID).filter { !affected.contains($0.key) }])
        var saved = false
        do {
            let stored = try await backend.upsert(upserts)
            saved = true
            try await backend.delete(userID: userID, showID: showID, episodes: deletes)
            let storedKeys = Set(stored.map(\.key))
            place([showID: stored + episodes(forShow: showID).filter { !storedKeys.contains($0.key) }])
            return true
        } catch {
            errorMessage = DataError.message(for: error)
            if saved {
                await reconcile(showID: showID)
            } else {
                place([showID: previous + episodes(forShow: showID).filter { !affected.contains($0.key) }])
            }
            return false
        }
    }

    /// After a partly saved change, takes the server's rows as the truth.
    private func reconcile(showID: Int) async {
        guard let rows = try? await backend.fetch(userID: userID, showID: showID) else { return }
        place([showID: rows])
    }
}
