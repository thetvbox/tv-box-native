import Foundation

/// A show from the recap's year, and how many of its episodes were watched or how many times it was rewatched.
public nonisolated struct RecapShow: Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let posterPath: String?
    public let count: Int

    public init(id: Int, name: String, posterPath: String?, count: Int) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
        self.count = count
    }
}
