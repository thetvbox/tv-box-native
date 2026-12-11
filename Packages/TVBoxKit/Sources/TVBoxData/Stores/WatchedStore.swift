import Foundation
import Observation

/// The episodes a user has watched, by show, with optimistic marking and unmarking.
@MainActor
@Observable
public final class WatchedStore {
    public private(set) var episodesByShow: [Int: [EpisodeWatched]] = [:] {
        didSet { revision &+= 1 }
    }
    /// Goes up whenever any watched episode or total changes, so a screen can reuse what it worked out until then.
    public private(set) var revision = 0
    public private(set) var phaseByShow: [Int: LoadPhase] = [:]
    public private(set) var errorMessage: String?
    public private(set) var summariesPhase: LoadPhase = .idle
    /// Counts changes made to each show here, so a read that overlapped one doesn't wipe it out.
    @ObservationIgnored private var writes: [Int: Int] = [:]
    private var fetchedSummaries: [ShowWatchSummary] = [] {
        didSet { revision &+= 1 }
    }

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

    public func watchedKeys(forShow showID: Int) -> Set<EpisodeKey> {
        Set(episodes(forShow: showID).map(\.key))
    }

    /// Every show's watch totals: worked out from the episodes loaded here where a show has them, else the server's rollup.
    public var summaries: [ShowWatchSummary] {
        let local = episodesByShow.values.compactMap { ShowWatchSummary(episodes: $0) }
        return local + fetchedSummaries.filter { episodesByShow[$0.showID] == nil }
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
        summariesPhase = .loading
        do {
            fetchedSummaries = try await backend.fetchShowSummaries(userID: userID)
            summariesPhase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            summariesPhase = .failed
        }
    }

    public func load(showID: Int) async {
        let before = phaseByShow[showID]
        phaseByShow[showID] = .loading
        errorMessage = nil
        let generation = writes[showID]
        do {
            let fetched = try await backend.fetch(userID: userID, showID: showID)
            if writes[showID] == generation { episodesByShow[showID] = fetched }
            phaseByShow[showID] = .loaded
        } catch where DataError.isCancellation(error) {
            phaseByShow[showID] = before
        } catch {
            errorMessage = DataError.message(for: error)
            phaseByShow[showID] = .failed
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
        writes[showID, default: 0] += 1
        episodesByShow[showID] = upserts + episodes(forShow: showID).filter { !affected.contains($0.key) }
        var saved = false
        do {
            let stored = try await backend.upsert(upserts)
            saved = true
            try await backend.delete(userID: userID, showID: showID, episodes: deletes)
            let storedKeys = Set(stored.map(\.key))
            episodesByShow[showID] = stored + episodes(forShow: showID).filter { !storedKeys.contains($0.key) }
            return true
        } catch {
            errorMessage = DataError.message(for: error)
            if saved {
                await reconcile(showID: showID)
            } else {
                episodesByShow[showID] = previous + episodes(forShow: showID).filter { !affected.contains($0.key) }
            }
            return false
        }
    }

    /// After a partly saved change, takes the server's rows as the truth.
    private func reconcile(showID: Int) async {
        guard let rows = try? await backend.fetch(userID: userID, showID: showID) else { return }
        episodesByShow[showID] = rows
    }
}
