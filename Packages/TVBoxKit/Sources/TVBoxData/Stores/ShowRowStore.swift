import Foundation
import Observation

/// One user's rows of a kind (watchlist, dropped, started, dismissed, ratings), with optimistic changes.
@MainActor
@Observable
public final class ShowRowStore<Row: TrackedShowRow>: ReadingStore {
    public private(set) var rows: [Row] = [] {
        didSet {
            revision &+= 1
            byShow = Dictionary(rows.map { ($0.showID, $0) }) { first, _ in first }
        }
    }
    /// The rows by show, so asking about one never reads through them all.
    private var byShow: [Int: Row] = [:]
    /// Goes up whenever the rows change, so a screen can reuse what it worked out until then.
    public private(set) var revision = 0
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ShowRowBackend<Row>
    private let userID: UUID
    @ObservationIgnored private var changes = LocalChanges<Int>()

    public init(backend: any ShowRowBackend<Row>, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func row(forShow showID: Int) -> Row? {
        byShow[showID]
    }

    public func contains(showID: Int) -> Bool {
        row(forShow: showID) != nil
    }

    public func dismissError() {
        errorMessage = nil
    }

    /// Shows rows kept from last time before anything is read, so a screen draws at once; the next read replaces them.
    func restore(_ kept: [Row]) {
        guard phase == .idle else { return }
        rows = kept
        phase = .loaded
    }

    /// Reads the rows, keeping any changed here while the read ran.
    public func load() async {
        let before = changes
        await read {
            let fetched = try await backend.fetch(userID: userID)
            rows = changes.merging(fetched, into: rows, since: before, by: \.showID)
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
    func removeRestorably(showID: Int) async -> UndoReversal? {
        guard let index = rows.firstIndex(where: { $0.showID == showID }) else { return nil }
        let removed = rows[index]
        errorMessage = nil
        changes.begin(showID)
        defer { changes.end(showID) }
        rows = rows.filter { $0.showID != showID }
        do {
            try await backend.delete(userID: userID, showID: showID)
            return { [weak self] in
                guard let self else { return nil }
                return reversal(await save(removed, at: index, undoMessage: nil))
            }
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
        changes.begin(row.showID)
        defer { changes.end(row.showID) }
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
        undo.offer(message, reverse: { [weak self] in
            guard let self else { return nil }
            if let previous {
                return reversal(await save(previous, at: previousIndex, undoMessage: nil))
            }
            return reversal(await remove(showID: showID))
        })
    }
}
