import Foundation
import Observation

/// The shows on one list in the owner's order, newest unordered ones first, with optimistic removal, undo, and reordering.
@MainActor
@Observable
public final class ListItemsStore: ReadingStore {
    public private(set) var items: [ShowListItem] = [] {
        didSet { onItemsChange?(items) }
    }
    /// Told the list's shows after every change, so a summary elsewhere can follow, even after the list's page has closed.
    @ObservationIgnored public var onItemsChange: (([ShowListItem]) -> Void)?
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ListsBackend
    private let listID: UUID

    public init(backend: any ListsBackend, listID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.listID = listID
        self.undo = undo
    }

    public func load() async {
        await read { items = try await backend.fetchItems(listID: listID) }
    }

    @discardableResult
    public func add(show: ShowRef, at date: Date) async -> Bool {
        guard !items.contains(where: { $0.showID == show.id }) else { return true }
        let draft = ShowListItem.draft(listID: listID, show: show, at: date)
        errorMessage = nil
        items.insert(draft, at: items.firstIndex { $0.addedAt < date } ?? items.endIndex)
        do {
            let stored = try await backend.addShow(draft)
            items = items.map { $0.id == draft.id ? stored : $0 }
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
                undo.offer(undoMessage, reverse: { [self] in reversal(await restore(removed)) })
            }
            return true
        } catch {
            items.reinsert(removed, at: index)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Puts the shows in a new order at once, going back to the old one if saving fails.
    @discardableResult
    public func reorder(_ showIDs: [Int]) async -> Bool {
        let previous = items
        let place = Dictionary(showIDs.enumerated().map { ($1, $0) }) { first, _ in first }
        let reordered = items.sorted { (place[$0.showID] ?? Int.max) < (place[$1.showID] ?? Int.max) }
        guard reordered.map(\.showID) != previous.map(\.showID) else { return true }
        errorMessage = nil
        items = reordered
        do {
            try await backend.reorderShows(listID: listID, showIDs: reordered.map(\.showID))
            return true
        } catch {
            items = previous
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func restore(_ item: ShowListItem) async -> Bool {
        let show = ShowRef(id: item.showID, name: item.showName, posterPath: item.showPosterPath)
        return await add(show: show, at: item.addedAt)
    }
}
