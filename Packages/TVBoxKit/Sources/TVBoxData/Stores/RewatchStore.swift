import Foundation
import Observation

/// One user's logged rewatches, newest first.
@MainActor
@Observable
public final class RewatchStore {
    public private(set) var rewatches: [ShowRewatch] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any RewatchBackend
    private let userID: UUID

    public init(backend: any RewatchBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func count(forShow showID: Int) -> Int {
        rewatches.count { $0.showID == showID }
    }

    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            rewatches = try await backend.fetchRecent(userID: userID)
            phase = .loaded
        } catch {
            errorMessage = error.localizedDescription
            phase = .failed
        }
    }

    /// Logs a rewatch; `undoMessage` offers to take it back.
    @discardableResult
    public func add(show: ShowRef, at date: Date, undoMessage: String? = nil) async -> Bool {
        let draft = ShowRewatch.draft(userID: userID, show: show, at: date)
        let before = rewatches
        errorMessage = nil
        rewatches.insert(draft, at: 0)
        do {
            let stored = try await backend.insert(draft)
            rewatches = rewatches.map { $0.id == draft.id ? stored : $0 }
            if let undoMessage {
                undo.offer(undoMessage) { [weak self] in await self?.remove(id: stored.id) }
            }
            return true
        } catch {
            rewatches = before
            errorMessage = error.localizedDescription
            return false
        }
    }

    @discardableResult
    public func remove(id: UUID) async -> Bool {
        let before = rewatches
        errorMessage = nil
        rewatches = rewatches.filter { $0.id != id }
        do {
            try await backend.delete(id: id)
            return true
        } catch {
            rewatches = before
            errorMessage = error.localizedDescription
            return false
        }
    }
}
