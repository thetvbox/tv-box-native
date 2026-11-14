import Foundation
import Observation
import TVBoxData

/// One member's list and its shows; its owner can take shows off, with an undo, or delete the whole list.
@MainActor
@Observable
public final class ListDetailModel {
    public private(set) var list: ShowList?
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var saveError: String?

    @ObservationIgnored private let listID: UUID
    @ObservationIgnored private let ownerID: UUID
    @ObservationIgnored private let viewerID: UUID
    @ObservationIgnored private let backend: any ListsBackend
    @ObservationIgnored private let store: ListItemsStore
    @ObservationIgnored private let viewerLists: ListsStore

    /// `viewerLists` are the signed-in member's own lists, kept in step when they change the list here.
    public init(listID: UUID, ownerID: UUID, viewerID: UUID, backend: any ListsBackend, viewerLists: ListsStore) {
        self.listID = listID
        self.ownerID = ownerID
        self.viewerID = viewerID
        self.backend = backend
        self.viewerLists = viewerLists
        store = ListItemsStore(backend: backend, listID: listID, undo: viewerLists.undo)
    }

    public var items: [ShowListItem] { store.items }

    /// The undo offer a removal here leaves behind.
    public var undo: UndoSlot { store.undo }

    /// Only the list's owner changes it.
    public var isOwner: Bool {
        list?.userID == viewerID
    }

    /// True once the list turned out not to exist, or not to be this member's.
    public var isMissing: Bool {
        phase == .loaded && list == nil
    }

    /// Reads the list and its shows the first time, or again after a failure.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        loadError = nil
        do {
            guard let found = try await backend.fetchList(id: listID), found.userID == ownerID else {
                phase = .loaded
                return
            }
            await store.load()
            if let message = store.errorMessage { throw ListLoadError(message: message) }
            list = found
            phase = .loaded
        } catch {
            loadError = (error as? ListLoadError)?.message ?? DataError.message(for: error)
            phase = .failed
        }
    }

    /// Takes a show off the list, with an undo.
    public func remove(_ item: ShowListItem) async {
        guard isOwner, let list else { return }
        let message = String(localized: "Removed \(item.showName) from \(list.name)", bundle: .module)
        if !(await store.remove(showID: item.showID, undoMessage: message)) { saveError = store.errorMessage }
    }

    /// Deletes the whole list; true once it is gone.
    public func delete() async -> Bool {
        guard isOwner else { return false }
        if viewerLists.phase.needsLoad { await viewerLists.load() }
        guard await viewerLists.delete(id: listID) else {
            saveError = viewerLists.errorMessage
            return false
        }
        return true
    }

    /// Brings the owner's Lists section in line with what changed here.
    public func syncSummary() {
        guard isOwner else { return }
        viewerLists.reflect(items, onList: listID)
    }

    public func dismissSaveError() {
        saveError = nil
    }
}

/// A list's shows that couldn't be read, with the message to show.
private nonisolated struct ListLoadError: Error {
    let message: String
}
