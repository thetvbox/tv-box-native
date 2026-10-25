import Foundation

/// A row joined with the username of the member it belongs to.
public nonisolated struct WithUser<Row: Decodable & Sendable>: Decodable, Sendable {
    public let row: Row
    public let username: String?

    public init(row: Row, username: String?) {
        self.row = row
        self.username = username
    }

    public init(from decoder: any Decoder) throws {
        row = try Row(from: decoder)
        let container = try decoder.container(keyedBy: JoinKey.self)
        username = try container.decodeIfPresent(UsernameBox.self, forKey: .users)?.username
    }

    private enum JoinKey: String, CodingKey {
        case users
    }

    private struct UsernameBox: Decodable {
        let username: String
    }
}

extension WithUser: Equatable where Row: Equatable {}
