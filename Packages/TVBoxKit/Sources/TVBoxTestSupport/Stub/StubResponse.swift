import Foundation

/// A canned HTTP answer returned by a `StubServer`.
public struct StubResponse: Sendable {
    public let status: Int
    public let body: Data

    public static let okStatus = 200

    public static func json(_ text: String, status: Int = okStatus) -> StubResponse {
        StubResponse(status: status, body: Data(text.utf8))
    }

    public static func empty(status: Int = okStatus) -> StubResponse {
        StubResponse(status: status, body: Data())
    }
}
