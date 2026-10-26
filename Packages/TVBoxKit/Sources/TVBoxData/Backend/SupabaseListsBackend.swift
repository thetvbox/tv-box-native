import Foundation
import Supabase

/// Stores lists in `show_lists` and their shows in `show_list_items`.
public nonisolated final class SupabaseListsBackend: ListsBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchLists(userID: UUID) async throws -> [ShowListSummary] {
        let rows: [ListWithCount] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.showLists)
                .select(DataSchema.Select.listsWithCount)
                .eq(DataSchema.Column.userID, value: userID)
                .order(DataSchema.Column.updatedAt, ascending: false)
        )
        return rows.map { ShowListSummary(list: $0.list, itemCount: $0.itemCount) }
    }

    public func fetchList(id: UUID) async throws -> ShowList? {
        try await client.from(DataSchema.Table.showLists)
            .select()
            .eq(DataSchema.Column.id, value: id)
            .maybeSingle()
            .execute()
            .value
    }

    public func fetchItems(listID: UUID) async throws -> [ShowListItem] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.showListItems)
                .select()
                .eq(DataSchema.Column.listID, value: listID)
                .order(DataSchema.Column.addedAt, ascending: false)
        )
    }

    public func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> {
        let rows: [MembershipRow] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.showListItems)
                .select(DataSchema.Select.listMembership)
                .eq(DataSchema.Column.showID, value: showID)
                .eq(DataSchema.Select.listOwnerFilter, value: userID)
        )
        return Set(rows.map(\.listID))
    }

    public func createList(userID: UUID, name: String, description: String?) async throws -> ShowList {
        try await SupabaseRows.row(
            client.from(DataSchema.Table.showLists)
                .insert(NewList(userID: userID, name: name, description: description))
                .select()
        )
    }

    public func deleteList(id: UUID) async throws {
        try await client.from(DataSchema.Table.showLists)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.id, value: id)
            .execute()
    }

    public func addShow(_ item: ShowListItem) async throws -> ShowListItem {
        let payload = try SupabaseRows.payload(of: item, nullable: DataSchema.listItemNullableColumns)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.showListItems)
                .upsert(payload, onConflict: DataSchema.Conflict.listShow)
                .select()
        )
    }

    public func removeShow(listID: UUID, showID: Int) async throws {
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
    let description: String?

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case name, description
    }
}

private nonisolated struct MembershipRow: Decodable {
    let listID: UUID

    enum CodingKeys: String, CodingKey {
        case listID = "list_id"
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
