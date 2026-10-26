import Foundation
import Observation

/// The shows on one list, with optimistic removal and undo.
@MainActor
@Observable
public final class ListItemsStore {
    public private(set) var items: [ShowListItem] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ListsBackend
    private let listID: UUID

    public init(backend: any ListsBackend, listID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.listID = listID
        self.undo = undo
    }

    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            items = try await backend.fetchItems(listID: listID)
            phase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }

    @discardableResult
    public func add(show: ShowRef, at date: Date) async -> Bool {
        guard !items.contains(where: { $0.showID == show.id }) else { return true }
        let draft = ShowListItem.draft(listID: listID, show: show, at: date)
        errorMessage = nil
        items.insert(draft, at: 0)
        do {
            let stored = try await backend.addShow(draft)
            items = [stored] + items.filter { $0.id != draft.id }
            return true
        } catch {
            items = items.filter { $0.id != draft.id }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Removes a show from the list; `undoMessage` offers to put it back.
    @discardableResult
    public func remove(showID: Int, undoMessage: String? = nil) async -> Bool {
        guard let index = items.firstIndex(where: { $0.showID == showID }) else { return true }
        let removed = items[index]
        errorMessage = nil
        items = items.filter { $0.showID != showID }
        do {
            try await backend.removeShow(listID: listID, showID: showID)
            if let undoMessage {
                undo.offer(undoMessage) { [weak self] in await self?.restore(removed) }
            }
            return true
        } catch {
            items.reinsert(removed, at: index)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func restore(_ item: ShowListItem) async {
        let show = ShowRef(id: item.showID, name: item.showName, posterPath: item.showPosterPath)
        await add(show: show, at: item.addedAt)
    }
}
