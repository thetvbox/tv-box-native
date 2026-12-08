import Foundation

/// A named list of shows owned by one user.
public nonisolated struct ShowList: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let userID: UUID
    public let name: String
    public let description: String?
    public let createdAt: Date
    public let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case name
        case description
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// A list together with how many shows are on it and the posters of its newest few, for its cover.
public nonisolated struct ShowListSummary: Codable, Equatable, Sendable {
    public let list: ShowList
    public let itemCount: Int
    public let coverPosterPaths: [String?]

    public init(list: ShowList, itemCount: Int, coverPosterPaths: [String?] = []) {
        self.list = list
        self.itemCount = itemCount
        self.coverPosterPaths = coverPosterPaths
    }
}

/// One show on a list.
public nonisolated struct ShowListItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let listID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let addedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case listID = "list_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case addedAt = "added_at"
    }

    public static func draft(listID: UUID, show: ShowRef, at date: Date) -> ShowListItem {
        ShowListItem(id: UUID(), listID: listID, showID: show.id, showName: show.name, showPosterPath: show.posterPath, addedAt: date)
    }
}
