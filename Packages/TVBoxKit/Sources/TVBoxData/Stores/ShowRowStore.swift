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

    public func dismissError() {
        errorMessage = nil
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

    /// Adds or replaces the row for its show at the top; `undoMessage` offers to reverse the change.
    @discardableResult
    public func save(_ row: Row, undoMessage: String? = nil) async -> Bool {
        await save(row, at: nil, undoMessage: undoMessage)
    }

    /// Removes the show's row; `undoMessage` offers to put it back where it was.
    @discardableResult
    public func remove(showID: Int, undoMessage: String? = nil) async -> Bool {
        guard let restore = await removeRestorably(showID: showID) else { return !contains(showID: showID) }
        if let undoMessage { undo.offer(undoMessage, reverse: restore) }
        return true
    }

    /// Removes the show's row and hands back how to put it back in its place, or nil when there was none or the removal failed.
    func removeRestorably(showID: Int) async -> (() async -> Void)? {
        guard let index = rows.firstIndex(where: { $0.showID == showID }) else { return nil }
        let removed = rows[index]
        errorMessage = nil
        rows = rows.filter { $0.showID != showID }
        do {
            try await backend.delete(userID: userID, showID: showID)
            return { [weak self] in await self?.save(removed, at: index, undoMessage: nil) }
        } catch {
            rows.reinsert(removed, at: index)
            errorMessage = DataError.message(for: error)
            return nil
        }
    }

    /// Saves a row at `position`, or at the top; a failed save puts back what was there, where it was.
    @discardableResult
    private func save(_ row: Row, at position: Int?, undoMessage: String?) async -> Bool {
        let previousIndex = rows.firstIndex { $0.showID == row.showID }
        let previous = previousIndex.map { rows[$0] }
        let index = position ?? 0
        errorMessage = nil
        rows = placing(row, at: index)
        do {
            let stored = try await backend.upsert(row)
            rows = placing(stored, at: index)
            if let undoMessage {
                offerUndoOfSave(message: undoMessage, previous: previous, previousIndex: previousIndex, showID: row.showID)
            }
            return true
        } catch {
            rows = rows.filter { $0.showID != row.showID }
            if let previous, let previousIndex { rows.reinsert(previous, at: previousIndex) }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func placing(_ row: Row, at index: Int) -> [Row] {
        var placed = rows.filter { $0.showID != row.showID }
        placed.reinsert(row, at: index)
        return placed
    }

    private func offerUndoOfSave(message: String, previous: Row?, previousIndex: Int?, showID: Int) {
        undo.offer(message) { [weak self] in
            if let previous {
                await self?.save(previous, at: previousIndex, undoMessage: nil)
            } else {
                await self?.remove(showID: showID)
            }
        }
    }
}
