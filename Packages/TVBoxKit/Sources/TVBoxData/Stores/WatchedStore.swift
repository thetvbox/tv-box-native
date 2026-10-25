import Foundation
import Observation

/// The episodes a user has watched, by show, with optimistic marking and unmarking.
@MainActor
@Observable
public final class WatchedStore {
    public private(set) var episodesByShow: [Int: [EpisodeWatched]] = [:]
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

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

    public func watchedKeys(forShow showID: Int) -> Set<EpisodeKey> {
        Set(episodes(forShow: showID).map(\.key))
    }

    public func load(showID: Int) async {
        phase = .loading
        errorMessage = nil
        do {
            episodesByShow[showID] = try await backend.fetch(userID: userID, showID: showID)
            phase = .loaded
        } catch {
            errorMessage = error.localizedDescription
            phase = .failed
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
        let drafts = episodes.map {
            EpisodeWatched.draft(userID: userID, show: show, totalEpisodes: totalEpisodes, episode: $0, at: date, dateUnknown: dateUnknown)
        }
        let existing = byKey(self.episodes(forShow: show.id))
        let overwritten = drafts.compactMap { existing[$0.key] }
        let added = drafts.map(\.key).filter { existing[$0] == nil }
        let succeeded = await apply(showID: show.id, upserts: drafts, deletes: [])
        if succeeded, let undoMessage {
            undo.offer(undoMessage) { [weak self] in
                await self?.apply(showID: show.id, upserts: overwritten, deletes: added)
            }
        }
        return succeeded
    }

    /// Unmarks episodes; `undoMessage` offers to mark them again.
    @discardableResult
    public func unmark(showID: Int, keys: [EpisodeKey], undoMessage: String? = nil) async -> Bool {
        let wanted = Set(keys)
        let removed = episodes(forShow: showID).filter { wanted.contains($0.key) }
        guard !removed.isEmpty else { return true }
        let succeeded = await apply(showID: showID, upserts: [], deletes: removed.map(\.key))
        if succeeded, let undoMessage {
            undo.offer(undoMessage) { [weak self] in
                await self?.apply(showID: showID, upserts: removed, deletes: [])
            }
        }
        return succeeded
    }

    private func byKey(_ rows: [EpisodeWatched]) -> [EpisodeKey: EpisodeWatched] {
        rows.reduce(into: [:]) { $0[$1.key] = $1 }
    }

    /// Applies both kinds of change locally at once, then saves them, restoring the old state on failure.
    @discardableResult
    func apply(showID: Int, upserts: [EpisodeWatched], deletes: [EpisodeKey]) async -> Bool {
        let before = episodesByShow[showID]
        let removedKeys = Set(deletes).union(upserts.map(\.key))
        errorMessage = nil
        episodesByShow[showID] = upserts + episodes(forShow: showID).filter { !removedKeys.contains($0.key) }
        do {
            let stored = try await backend.upsert(upserts)
            try await backend.delete(userID: userID, showID: showID, episodes: deletes)
            let storedByKey = byKey(stored)
            episodesByShow[showID] = episodes(forShow: showID).map { storedByKey[$0.key] ?? $0 }
            return true
        } catch {
            episodesByShow[showID] = before
            errorMessage = error.localizedDescription
            return false
        }
    }
}
