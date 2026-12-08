import Foundation
import Observation

/// One user's lists, plus which of them contain the show being looked at.
@MainActor
@Observable
public final class ListsStore: ReadingStore {
    public private(set) var lists: [ShowListSummary] = []
    public private(set) var membership: Set<UUID> = []
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any ListsBackend
    private let userID: UUID
    private var pendingToggles: Set<UUID> = []

    public init(backend: any ListsBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func load() async {
        await read { lists = try await backend.fetchLists(userID: userID) }
    }

    /// Shows lists kept from last time before anything is read; the next read replaces them.
    func restore(_ kept: [ShowListSummary]) {
        guard phase == .idle else { return }
        lists = kept
        phase = .loaded
    }

    public func loadMembership(showID: Int) async {
        errorMessage = nil
        do {
            membership = try await backend.fetchMembership(userID: userID, showID: showID)
        } catch {
            errorMessage = DataError.message(for: error)
        }
    }

    @discardableResult
    public func create(name: String, description: String?) async -> ShowList? {
        errorMessage = nil
        do {
            let list = try await backend.createList(userID: userID, name: name, description: description)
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
        guard pendingToggles.insert(listID).inserted else { return true }
        defer { pendingToggles.remove(listID) }
        let wasMember = membership.contains(listID)
        errorMessage = nil
        setMembership(!wasMember, ofList: listID)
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
            setMembership(wasMember, ofList: listID)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Adds the show back to a list it was removed from, unless it is already back.
    private func putBack(show: ShowRef, onList listID: UUID, at date: Date) async -> Bool {
        guard !membership.contains(listID) else { return true }
        return await toggle(show: show, onList: listID, at: date)
    }

    private func setMembership(_ isMember: Bool, ofList listID: UUID) {
        if isMember { membership.insert(listID) } else { membership.remove(listID) }
        adjustCount(of: listID, by: isMember ? 1 : -1)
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
