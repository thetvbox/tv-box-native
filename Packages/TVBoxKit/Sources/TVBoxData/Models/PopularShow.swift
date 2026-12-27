import Foundation

/// A show many members are watching this week, with how many and never who.
public nonisolated struct PopularShow: Decodable, Identifiable, Equatable, Sendable {
    public let rank: Int
    public let showID: Int
    public let name: String
    public let posterPath: String?
    public let memberCount: Int

    public var id: Int { showID }
    public var ref: ShowRef { ShowRef(id: showID, name: name, posterPath: posterPath) }

    enum CodingKeys: String, CodingKey {
        case rank
        case showID = "show_id"
        case name = "show_name"
        case posterPath = "show_poster_path"
        case memberCount = "members"
    }

    public init(rank: Int, showID: Int, name: String, posterPath: String?, memberCount: Int) {
        self.rank = rank
        self.showID = showID
        self.name = name
        self.posterPath = posterPath
        self.memberCount = memberCount
    }
}
