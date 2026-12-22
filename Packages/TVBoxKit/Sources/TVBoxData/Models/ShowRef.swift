import Foundation

/// The identity of a show, carried by every row written about it.
public nonisolated struct ShowRef: Codable, Equatable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let posterPath: String?

    public init(id: Int, name: String, posterPath: String?) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
    }
}
