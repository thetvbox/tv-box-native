import Foundation
import Supabase

/// Stores lists in `show_lists` and their shows in `show_list_items`.
nonisolated final class SupabaseListsBackend: ListsBackend {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func fetchLists(userID: UUID) async throws -> [ShowListSummary] {
        let rows: [ListWithCount] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.showLists)
                .select(DataSchema.Select.listsWithCount)
                .eq(DataSchema.Column.userID, value: userID)
                .order(DataSchema.Column.updatedAt, ascending: false)
        )
        let counts = Dictionary(rows.map { ($0.list.id, $0.itemCount) }) { first, _ in first }
        let covers = try await coverPosterPaths(itemCounts: counts)
        return rows.map { ShowListSummary(list: $0.list, itemCount: $0.itemCount, coverPosterPaths: covers[$0.list.id] ?? []) }
    }

    /// The posters of each list's newest shows, read for every list in one request, then alone for lists that request cut short.
    private func coverPosterPaths(itemCounts: [UUID: Int]) async throws -> [UUID: [String?]] {
        guard !itemCounts.isEmpty else { return [:] }
        let rows = try await coverRows(listIDs: Array(itemCounts.keys), limit: DataLimits.postgrestMaxRowsPerRequest)
        var covers = Dictionary(grouping: rows, by: \.listID).mapValues { Array($0.prefix(DataLimits.listCoverCount).map(\.posterPath)) }
        guard rows.count >= DataLimits.postgrestMaxRowsPerRequest else { return covers }
        let short = itemCounts.filter { id, count in covers[id, default: []].count < min(count, DataLimits.listCoverCount) }.map(\.key)
        let refilled = await boundedResults(for: short) { [self] id in
            try? await coverRows(listIDs: [id], limit: DataLimits.listCoverCount).map(\.posterPath)
        }
        covers.merge(refilled) { _, new in new }
        return covers
    }

    private func coverRows(listIDs: [UUID], limit: Int) async throws -> [CoverRow] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.showListItems)
                .select(DataSchema.Select.listCovers)
                .in(DataSchema.Column.listID, values: listIDs)
                .order(DataSchema.Column.position, ascending: true, nullsFirst: true)
                .order(DataSchema.Column.addedAt, ascending: false)
                .limit(limit)
        )
    }

    func fetchList(id: UUID) async throws -> ShowList? {
        try await client.from(DataSchema.Table.showLists)
            .select()
            .eq(DataSchema.Column.id, value: id)
            .maybeSingle()
            .execute()
            .value
    }

    func fetchItems(listID: UUID) async throws -> [ShowListItem] {
        try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { [client] from, to in
            client.from(DataSchema.Table.showListItems)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.listID, value: listID)
                .order(DataSchema.Column.position, ascending: true, nullsFirst: true)
                .order(DataSchema.Column.addedAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> {
        let rows: [MembershipRow] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.showListItems)
                .select(DataSchema.Select.listMembership)
                .eq(DataSchema.Column.showID, value: showID)
                .eq(DataSchema.Select.listOwnerFilter, value: userID)
        )
        return Set(rows.map(\.listID))
    }

    func createList(userID: UUID, name: String) async throws -> ShowList {
        try await SupabaseRows.row(
            client.from(DataSchema.Table.showLists)
                .insert(NewList(userID: userID, name: name))
                .select()
        )
    }

    func deleteList(id: UUID) async throws {
        try await client.from(DataSchema.Table.showLists)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.id, value: id)
            .execute()
    }

    func addShow(_ item: ShowListItem) async throws -> ShowListItem {
        let payload = try SupabaseRows.payload(of: item, nullable: DataSchema.listItemNullableColumns)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.showListItems)
                .upsert(payload, onConflict: DataSchema.Conflict.listShow)
                .select()
        )
    }

    func reorderShows(listID: UUID, showIDs: [Int]) async throws {
        try await client.rpc(DataSchema.RPC.reorderListItems, params: ReorderParams(listID: listID, showIDs: showIDs)).execute()
    }

    func removeShow(listID: UUID, showID: Int) async throws {
        try await client.from(DataSchema.Table.showListItems)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.listID, value: listID)
            .eq(DataSchema.Column.showID, value: showID)
            .execute()
    }
}

private nonisolated struct NewList: Encodable {
    let userID: UUID
    let name: String

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case name
    }
}

private nonisolated struct ReorderParams: Encodable, Sendable {
    let listID: UUID
    let showIDs: [Int]

    enum CodingKeys: String, CodingKey {
        case listID = "p_list_id"
        case showIDs = "p_show_ids"
    }
}

private nonisolated struct MembershipRow: Decodable {
    let listID: UUID

    enum CodingKeys: String, CodingKey {
        case listID = "list_id"
    }
}

private nonisolated struct CoverRow: Decodable, Sendable {
    let listID: UUID
    let posterPath: String?

    enum CodingKeys: String, CodingKey {
        case listID = "list_id"
        case posterPath = "show_poster_path"
    }
}

private nonisolated struct ListWithCount: Decodable {
    let list: ShowList
    let itemCount: Int

    init(from decoder: any Decoder) throws {
        list = try ShowList(from: decoder)
        let container = try decoder.container(keyedBy: CountKey.self)
        itemCount = try container.decodeIfPresent([CountBox].self, forKey: .items)?.first?.count ?? 0
    }

    private enum CountKey: String, CodingKey {
        case items = "show_list_items"
    }

    private struct CountBox: Decodable {
        let count: Int
    }
}
