import Foundation
import TVBoxCore
import Synchronization
import TVBoxData

/// The group's streaming corrections kept in memory for UI tests.
nonisolated final class OfflineStreamingOverrideBackend: StreamingOverrideBackend {
    private let overrides = Mutex<[Int: StreamingOverride]>([:])
    private let faults: OfflineFaults

    init(faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
    }

    func fetch(showID: Int) async throws -> StreamingOverride? {
        try await faults.failIfAsked()
        return overrides.withLock { $0[showID] }
    }

    func fetch(showIDs: [Int]) async throws -> [Int: StreamingOverride] {
        try await faults.failIfAsked()
        return overrides.withLock { stored in stored.filter { showIDs.contains($0.key) } }
    }

    func set(showID: Int, provider: ProviderChoice, updatedBy: UUID) async throws -> StreamingOverride {
        try await faults.failIfAsked()
        let fields: [String: Any] = [
            "id": UUID().uuidString, "show_id": showID, "provider_id": provider.id as Any? ?? NSNull(),
            "provider_name": provider.name, "provider_logo_path": provider.logoPath as Any? ?? NSNull(),
            "updated_by": updatedBy.uuidString, "updated_at": OfflineRows.timestamp(.now)
        ]
        guard let stored = OfflineRows.decode(StreamingOverride.self, fields) else { throw DataError.unreadableResponse }
        overrides.withLock { $0[showID] = stored }
        return stored
    }

    func clear(showID: Int) async throws {
        try await faults.failIfAsked()
        return overrides.withLock { $0[showID] = nil }
    }
}

/// Lists and their shows kept in memory for UI tests.
nonisolated final class OfflineListsBackend: ListsBackend {
    private struct Stored {
        var lists: [ShowList]
        var items: [ShowListItem]
        /// Each list's shows in the owner's order; ones added since come first, newest on top, as the server sorts them.
        var order: [UUID: [Int]] = [:]

        func sorted(_ listID: UUID) -> [ShowListItem] {
            let place = Dictionary((order[listID] ?? []).enumerated().map { ($1, $0) }) { first, _ in first }
            return items.filter { $0.listID == listID }.sorted { lhs, rhs in
                switch (place[lhs.showID], place[rhs.showID]) {
                case let (left?, right?): left < right
                case (nil, .some): true
                case (.some, nil): false
                case (nil, nil): lhs.addedAt > rhs.addedAt
                }
            }
        }
    }

    private let state: Mutex<Stored>
    private let faults: OfflineFaults

    init(lists: [ShowList] = [], items: [ShowListItem] = [], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        state = Mutex(Stored(lists: lists, items: items))
    }

    func fetchLists(userID: UUID) async throws -> [ShowListSummary] {
        try await faults.failIfAsked()
        return state.withLock { stored in
            stored.lists.filter { $0.userID == userID }.map { list in
                let items = stored.sorted(list.id)
                let covers = items.prefix(DataLimits.listCoverCount).map(\.showPosterPath)
                return ShowListSummary(list: list, itemCount: items.count, coverPosterPaths: Array(covers))
            }
        }
    }

    func fetchList(id: UUID) async throws -> ShowList? {
        try await faults.failIfAsked()
        return faults.isGone() ? nil : state.withLock { $0.lists.first { $0.id == id } }
    }

    func fetchItems(listID: UUID) async throws -> [ShowListItem] {
        try await faults.failIfAsked()
        return state.withLock { $0.sorted(listID) }
    }

    func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> {
        try await faults.failIfAsked()
        return state.withLock { stored in
            let owned = Set(stored.lists.filter { $0.userID == userID }.map(\.id))
            return Set(stored.items.filter { $0.showID == showID && owned.contains($0.listID) }.map(\.listID))
        }
    }

    func createList(userID: UUID, name: String, description: String?) async throws -> ShowList {
        try await faults.failIfAsked()
        let now = OfflineRows.timestamp(.now)
        let fields: [String: Any] = [
            "id": UUID().uuidString, "user_id": userID.uuidString, "name": name,
            "description": description as Any? ?? NSNull(), "created_at": now, "updated_at": now
        ]
        guard let list = OfflineRows.decode(ShowList.self, fields) else { throw DataError.unreadableResponse }
        state.withLock { $0.lists.insert(list, at: 0) }
        return list
    }

    func deleteList(id: UUID) async throws {
        try await faults.failIfAsked()
        return state.withLock { stored in
            stored.lists.removeAll { $0.id == id }
            stored.items.removeAll { $0.listID == id }
        }
    }

    func addShow(_ item: ShowListItem) async throws -> ShowListItem {
        try await faults.failIfAsked()
        state.withLock { $0.items.append(item) }
        return item
    }

    func reorderShows(listID: UUID, showIDs: [Int]) async throws {
        try await faults.failIfAsked()
        state.withLock { $0.order[listID] = showIDs }
    }

    func removeShow(listID: UUID, showID: Int) async throws {
        try await faults.failIfAsked()
        return state.withLock { $0.items.removeAll { $0.listID == listID && $0.showID == showID } }
    }
}
