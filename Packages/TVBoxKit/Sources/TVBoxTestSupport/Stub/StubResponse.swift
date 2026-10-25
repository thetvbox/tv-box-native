import Foundation

/// A canned HTTP answer returned by a `StubServer`.
public struct StubResponse: Sendable {
    public let status: Int
    public let body: Data
    public let headers: [String: String]

    public static let okStatus = 200
    public static let notAcceptableStatus = 406

    public static func json(_ text: String, status: Int = okStatus, headers: [String: String] = [:]) -> StubResponse {
        StubResponse(status: status, body: Data(text.utf8), headers: headers)
    }

    public static func empty(status: Int = okStatus) -> StubResponse {
        StubResponse(status: status, body: Data(), headers: [:])
    }

    /// What PostgREST answers when a single-row query matches nothing.
    public static let noRows = StubResponse.json(
        #"{"code":"PGRST116","details":"The result contains 0 rows","hint":null,"message":"Cannot coerce to a single object"}"#,
        status: notAcceptableStatus
    )

    /// A page of PostgREST rows that reports how many rows match in total.
    public static func page(_ rows: [String], from: Int = 0, total: Int) -> StubResponse {
        let last = rows.indices.last.map { from + $0 } ?? from
        return .json("[\(rows.joined(separator: ","))]", headers: ["Content-Range": "\(from)-\(last)/\(total)"])
    }
}
