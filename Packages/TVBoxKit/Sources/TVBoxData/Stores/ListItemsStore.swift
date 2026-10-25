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
            errorMessage = error.localizedDescription
            phase = .failed
        }
    }

    @discardableResult
    public func add(show: ShowRef, at date: Date) async -> Bool {
        guard !items.contains(where: { $0.showID == show.id }) else { return true }
        let draft = ShowListItem.draft(listID: listID, show: show, at: date)
        let before = items
        errorMessage = nil
        items.insert(draft, at: 0)
        do {
            let stored = try await backend.addShow(draft)
            items = items.map { $0.id == draft.id ? stored : $0 }
            return true
        } catch {
            items = before
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Removes a show from the list; `undoMessage` offers to put it back.
    @discardableResult
    public func remove(showID: Int, undoMessage: String? = nil) async -> Bool {
        guard let removed = items.first(where: { $0.showID == showID }) else { return true }
        let before = items
        errorMessage = nil
        items = items.filter { $0.showID != showID }
        do {
            try await backend.removeShow(listID: listID, showID: showID)
            if let undoMessage {
                undo.offer(undoMessage) { [weak self] in await self?.restore(removed) }
            }
            return true
        } catch {
            items = before
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func restore(_ item: ShowListItem) async {
        let show = ShowRef(id: item.showID, name: item.showName, posterPath: item.showPosterPath)
        await add(show: show, at: item.addedAt)
    }
}
