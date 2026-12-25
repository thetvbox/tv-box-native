import Foundation

/// Reads and writes a user's show lists and the shows on them.
public nonisolated protocol ListsBackend: Sendable {
    func fetchLists(userID: UUID) async throws -> [ShowListSummary]
    func fetchList(id: UUID) async throws -> ShowList?
    func fetchItems(listID: UUID) async throws -> [ShowListItem]
    func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID>
    func createList(userID: UUID, name: String, description: String?) async throws -> ShowList
    func deleteList(id: UUID) async throws
    func addShow(_ item: ShowListItem) async throws -> ShowListItem
    func removeShow(listID: UUID, showID: Int) async throws
    /// Puts the list's shows in the order given.
    func reorderShows(listID: UUID, showIDs: [Int]) async throws
}
