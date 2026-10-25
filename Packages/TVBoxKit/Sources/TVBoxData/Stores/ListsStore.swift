import Foundation
import Observation

/// One user's lists, plus which of them contain the show being looked at.
@MainActor
@Observable
public final class ListsStore {
    public private(set) var lists: [ShowListSummary] = []
    public private(set) var membership: Set<UUID> = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    private let backend: any ListsBackend
    private let userID: UUID

    public init(backend: any ListsBackend, userID: UUID) {
        self.backend = backend
        self.userID = userID
    }

    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            lists = try await backend.fetchLists(userID: userID)
            phase = .loaded
        } catch {
            errorMessage = error.localizedDescription
            phase = .failed
        }
    }

    public func loadMembership(showID: Int) async {
        errorMessage = nil
        do {
            membership = try await backend.fetchMembership(userID: userID, showID: showID)
        } catch {
            errorMessage = error.localizedDescription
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
            errorMessage = error.localizedDescription
            return nil
        }
    }

    @discardableResult
    public func delete(id: UUID) async -> Bool {
        let before = lists
        errorMessage = nil
        lists = lists.filter { $0.list.id != id }
        do {
            try await backend.deleteList(id: id)
            return true
        } catch {
            lists = before
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Adds the show to a list or takes it off, whichever it is not already.
    @discardableResult
    public func toggle(show: ShowRef, onList listID: UUID, at date: Date) async -> Bool {
        let wasMember = membership.contains(listID)
        let beforeLists = lists
        let beforeMembership = membership
        errorMessage = nil
        if wasMember { membership.remove(listID) } else { membership.insert(listID) }
        adjustCount(of: listID, by: wasMember ? -1 : 1)
        do {
            if wasMember {
                try await backend.removeShow(listID: listID, showID: show.id)
            } else {
                _ = try await backend.addShow(ShowListItem.draft(listID: listID, show: show, at: date))
            }
            return true
        } catch {
            lists = beforeLists
            membership = beforeMembership
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func adjustCount(of listID: UUID, by delta: Int) {
        lists = lists.map { summary in
            guard summary.list.id == listID else { return summary }
            return ShowListSummary(list: summary.list, itemCount: max(0, summary.itemCount + delta))
        }
    }
}
