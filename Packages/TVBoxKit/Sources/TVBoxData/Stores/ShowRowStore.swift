import Foundation
import Observation

/// One user's rows of a kind (watchlist, dropped, started, dismissed, ratings), with optimistic changes.
@MainActor
@Observable
public final class ShowRowStore<Row: TrackedShowRow> {
    public private(set) var rows: [Row] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ShowRowBackend<Row>
    private let userID: UUID

    public init(backend: any ShowRowBackend<Row>, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func row(forShow showID: Int) -> Row? {
        rows.first { $0.showID == showID }
    }

    public func contains(showID: Int) -> Bool {
        row(forShow: showID) != nil
    }

    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            rows = try await backend.fetch(userID: userID)
            phase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }

    /// Adds or replaces the row for its show; `undoMessage` offers to reverse the change.
    @discardableResult
    public func save(_ row: Row, undoMessage: String? = nil) async -> Bool {
        let previous = self.row(forShow: row.showID)
        errorMessage = nil
        rows = [row] + rows.filter { $0.showID != row.showID }
        do {
            let stored = try await backend.upsert(row)
            rows = [stored] + rows.filter { $0.showID != row.showID }
            if let undoMessage { offerUndoOfSave(message: undoMessage, previous: previous, showID: row.showID) }
            return true
        } catch {
            rows = rows.filter { $0.showID != row.showID }
            if let previous { rows.append(previous) }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Removes the row for a show; `undoMessage` offers to bring it back.
    @discardableResult
    public func remove(showID: Int, undoMessage: String? = nil) async -> Bool {
        guard let index = rows.firstIndex(where: { $0.showID == showID }) else { return true }
        let removed = rows[index]
        errorMessage = nil
        rows = rows.filter { $0.showID != showID }
        do {
            try await backend.delete(userID: userID, showID: showID)
            if let undoMessage {
                undo.offer(undoMessage) { [weak self] in await self?.save(removed) }
            }
            return true
        } catch {
            rows.reinsert(removed, at: index)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func offerUndoOfSave(message: String, previous: Row?, showID: Int) {
        undo.offer(message) { [weak self] in
            if let previous {
                await self?.save(previous)
            } else {
                await self?.remove(showID: showID)
            }
        }
    }
}
