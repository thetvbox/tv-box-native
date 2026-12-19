import Foundation
import TVBoxData

public final class FakeListsBackend: ListsBackend, @unchecked Sendable {
    public var lists: [ShowListSummary]
    public var items: [ShowListItem]
    public var membership: Set<UUID> = []
    public var failure: (any Error)?
    public var itemsFailure: (any Error)?
    public var created: ShowList?
    public var yieldsBeforeSaving = false

    public private(set) var addedShows: [ShowListItem] = []
    public private(set) var removedShows: [Int] = []
    public private(set) var deletedLists: [UUID] = []
    public private(set) var reorders: [[Int]] = []

    public init(lists: [ShowListSummary] = [], items: [ShowListItem] = []) {
        self.lists = lists
        self.items = items
    }

    public func fetchLists(userID: UUID) async throws -> [ShowListSummary] {
        if let failure { throw failure }
        return lists
    }

    public func fetchList(id: UUID) async throws -> ShowList? {
        if let failure { throw failure }
        return lists.first { $0.list.id == id }?.list
    }

    public func fetchItems(listID: UUID) async throws -> [ShowListItem] {
        if let failure = failure ?? itemsFailure { throw failure }
        return items.filter { $0.listID == listID }
    }

    public func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> {
        if let failure { throw failure }
        return membership
    }

    public func createList(userID: UUID, name: String, description: String?) async throws -> ShowList {
        if let failure { throw failure }
        return created ?? DataFixtures.list(user: userID, name: name, description: description)
    }

    public func deleteList(id: UUID) async throws {
        if let failure { throw failure }
        deletedLists.append(id)
    }

    public func addShow(_ item: ShowListItem) async throws -> ShowListItem {
        if yieldsBeforeSaving { await Task.yield() }
        if let failure { throw failure }
        addedShows.append(item)
        return item
    }

    public func removeShow(listID: UUID, showID: Int) async throws {
        if yieldsBeforeSaving { await Task.yield() }
        if let failure { throw failure }
        removedShows.append(showID)
    }

    public func reorderShows(listID: UUID, showIDs: [Int]) async throws {
        if yieldsBeforeSaving { await Task.yield() }
        if let failure { throw failure }
        reorders.append(showIDs)
    }
}
