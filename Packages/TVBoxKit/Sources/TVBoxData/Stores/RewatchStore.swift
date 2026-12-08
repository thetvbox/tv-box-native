import Foundation
import Observation

/// One user's logged rewatches, newest first.
@MainActor
@Observable
public final class RewatchStore: ReadingStore {
    public private(set) var rewatches: [ShowRewatch] = []
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any RewatchBackend
    private let userID: UUID

    public init(backend: any RewatchBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func load() async {
        await read { rewatches = try await backend.fetchRecent(userID: userID) }
    }

    /// Shows rewatches kept from last time before anything is read; the next read replaces them.
    func restore(_ kept: [ShowRewatch]) {
        guard phase == .idle else { return }
        rewatches = kept
        phase = .loaded
    }

    /// Logs a rewatch; `undoMessage` offers to take it back.
    @discardableResult
    public func add(show: ShowRef, at date: Date, undoMessage: String? = nil) async -> Bool {
        let draft = ShowRewatch.draft(userID: userID, show: show, at: date)
        errorMessage = nil
        rewatches.insert(draft, at: 0)
        do {
            let stored = try await backend.insert(draft)
            rewatches = [stored] + rewatches.filter { $0.id != draft.id }
            if let undoMessage {
                undo.offer(undoMessage, reverse: { [weak self] in
                    guard let self else { return nil }
                    return reversal(await remove(id: stored.id))
                })
            }
            return true
        } catch {
            rewatches = rewatches.filter { $0.id != draft.id }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Removes a logged rewatch; `undoMessage` offers to log it again.
    @discardableResult
    public func remove(id: UUID, undoMessage: String? = nil) async -> Bool {
        guard let index = rewatches.firstIndex(where: { $0.id == id }) else { return true }
        let removed = rewatches[index]
        errorMessage = nil
        rewatches.remove(at: index)
        do {
            try await backend.delete(id: id)
            if let undoMessage {
                undo.offer(undoMessage, reverse: { [weak self] in
                    guard let self else { return nil }
                    return reversal(await restore(removed))
                })
            }
            return true
        } catch {
            rewatches.reinsert(removed, at: index)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func restore(_ rewatch: ShowRewatch) async -> Bool {
        let show = ShowRef(id: rewatch.showID, name: rewatch.showName, posterPath: rewatch.showPosterPath)
        return await add(show: show, at: rewatch.rewatchedAt)
    }
}
