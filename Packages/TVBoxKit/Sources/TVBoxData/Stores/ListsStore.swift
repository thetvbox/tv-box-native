import Foundation
import Observation
import TVBoxCore

/// One user's lists, plus which of them hold the shows being looked at.
@MainActor
@Observable
public final class ListsStore: ReadingStore {
    public private(set) var lists: [ShowListSummary] = []
    /// The lists each show is on, for every show whose page is open.
    private var membership: [Int: Set<UUID>] = [:]
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ListsBackend
    private let userID: UUID
    private var pendingToggles: Set<ListPlace> = []
    @ObservationIgnored private var changes = LocalChanges<UUID>()

    public init(backend: any ListsBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    /// Reads the lists, keeping any changed here while the read ran.
    public func load() async {
        let before = changes
        await read {
            let fetched = try await backend.fetchLists(userID: userID)
            lists = changes.merging(fetched, into: lists, since: before, by: \.list.id)
        }
    }

    /// Shows lists kept from last time before anything is read; the next read replaces them.
    func restore(_ kept: [ShowListSummary]) {
        guard phase == .idle else { return }
        lists = kept
        phase = .loaded
    }

    public func isMember(showID: Int, ofList listID: UUID) -> Bool {
        membership[showID]?.contains(listID) ?? false
    }

    /// Reads which lists hold a show.
    public func loadMembership(showID: Int) async {
        errorMessage = nil
        do {
            membership[showID] = try await backend.fetchMembership(userID: userID, showID: showID)
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            errorMessage = DataError.message(for: error)
        }
    }

    /// Starts a new list, its name without the spaces around it; nil when it couldn't be saved.
    @discardableResult
    public func create(name: String) async -> ShowList? {
        errorMessage = nil
        do {
            let list = try await backend.createList(userID: userID, name: name.trimmed)
            changes.begin(list.id)
            defer { changes.end(list.id) }
            lists.insert(ShowListSummary(list: list, itemCount: 0), at: 0)
            return list
        } catch {
            errorMessage = DataError.message(for: error)
            return nil
        }
    }

    /// Deletes a list, even one this store hasn't read yet, putting it back if the server says no.
    @discardableResult
    public func delete(id: UUID) async -> Bool {
        let index = lists.firstIndex { $0.list.id == id }
        let removed = index.map { lists[$0] }
        errorMessage = nil
        changes.begin(id)
        defer { changes.end(id) }
        if let index { lists.remove(at: index) }
        do {
            try await backend.deleteList(id: id)
            return true
        } catch {
            if let index, let removed { lists.reinsert(removed, at: index) }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Adds the show to a list or takes it off; `undoMessage` offers to reverse a removal.
    @discardableResult
    public func toggle(show: ShowRef, onList listID: UUID, at date: Date, undoMessage: String? = nil) async -> Bool {
        // A second tap while the first saves is ignored, not a failure to report.
        let place = ListPlace(showID: show.id, listID: listID)
        guard pendingToggles.insert(place).inserted else { return true }
        defer { pendingToggles.remove(place) }
        let wasMember = isMember(showID: show.id, ofList: listID)
        errorMessage = nil
        changes.begin(listID)
        defer { changes.end(listID) }
        setMembership(!wasMember, at: place)
        do {
            if wasMember {
                try await backend.removeShow(listID: listID, showID: show.id)
                if let undoMessage {
                    undo.offer(undoMessage, reverse: { [weak self] in
                        guard let self else { return nil }
                        return reversal(await putBack(show: show, onList: listID, at: date))
                    })
                }
            } else {
                _ = try await backend.addShow(ShowListItem.draft(listID: listID, show: show, at: date))
            }
            return true
        } catch {
            setMembership(wasMember, at: place)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Adds the show back to a list it was removed from, unless it is already back.
    private func putBack(show: ShowRef, onList listID: UUID, at date: Date) async -> Bool {
        guard !isMember(showID: show.id, ofList: listID) else { return true }
        return await toggle(show: show, onList: listID, at: date)
    }

    private func setMembership(_ isMember: Bool, at place: ListPlace) {
        if isMember {
            membership[place.showID, default: []].insert(place.listID)
        } else {
            membership[place.showID]?.remove(place.listID)
        }
        adjustCount(of: place.listID, by: isMember ? 1 : -1)
    }

    private func adjustCount(of listID: UUID, by delta: Int) {
        lists = lists.map { summary in
            guard summary.list.id == listID else { return summary }
            let count = max(0, summary.itemCount + delta)
            return ShowListSummary(list: summary.list, itemCount: count, coverPosterPaths: summary.coverPosterPaths)
        }
    }

    /// Brings a list's count and cover in line with its shows after they changed on the list's own page.
    public func reflect(_ items: [ShowListItem], onList listID: UUID) {
        lists = lists.map { summary in
            guard summary.list.id == listID else { return summary }
            let covers = items.prefix(DataLimits.listCoverCount).map(\.showPosterPath)
            return ShowListSummary(list: summary.list, itemCount: items.count, coverPosterPaths: Array(covers))
        }
    }
}

/// One show on one list.
private nonisolated struct ListPlace: Hashable {
    let showID: Int
    let listID: UUID
}
