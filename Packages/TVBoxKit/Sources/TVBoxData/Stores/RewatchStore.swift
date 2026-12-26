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
    @ObservationIgnored private var changes = LocalChanges<UUID>()

    public init(backend: any RewatchBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    /// Reads the rewatches, keeping any logged or removed here while the read ran.
    public func load() async {
        let before = changes
        await read {
            let fetched = try await backend.fetchRecent(userID: userID)
            rewatches = changes.merging(fetched, into: rewatches, since: before, by: \.id)
        }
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
        changes.begin(draft.id)
        defer { changes.end(draft.id) }
        place(draft)
        do {
            let stored = try await backend.insert(draft)
            changes.begin(stored.id)
            defer { changes.end(stored.id) }
            rewatches = rewatches.filter { $0.id != draft.id && $0.id != stored.id }
            place(stored)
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
        changes.begin(id)
        defer { changes.end(id) }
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
            place(removed)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Puts a rewatch in its place by date.
    private func place(_ rewatch: ShowRewatch) {
        rewatches.insert(rewatch, at: rewatches.firstIndex { $0.rewatchedAt <= rewatch.rewatchedAt } ?? rewatches.endIndex)
    }

    private func restore(_ rewatch: ShowRewatch) async -> Bool {
        let show = rewatch.show
        return await add(show: show, at: rewatch.rewatchedAt)
    }
}
