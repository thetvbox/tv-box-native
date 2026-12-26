import Foundation
import TVBoxData

/// Someone the feed can be narrowed to, and how many of the feed's items and watching tiles are theirs.
public nonisolated struct ActivityPerson: Identifiable, Equatable, Sendable {
    public let member: Member
    public let count: Int

    public var id: UUID { member.id }
}

/// A genre the Watching Now shelf can be narrowed to, and how many of its shows have it.
public nonisolated struct ActivityGenre: Identifiable, Equatable, Sendable {
    public let genre: TmdbGenre
    public let count: Int

    public var id: Int { genre.id }
}
