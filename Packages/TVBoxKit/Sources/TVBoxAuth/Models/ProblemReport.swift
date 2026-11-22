import Foundation

/// A problem the member is reporting, with what the app knows about where it happened, as the `report-bug` function reads it.
public nonisolated struct ProblemReport: Encodable, Equatable, Sendable {
    public let title: String
    public let description: String
    public let username: String
    public let page: String
    public let appVersion: String
    public let userAgent: String
}

/// The issue the report became.
nonisolated struct FiledIssue: Decodable, Sendable {
    let url: URL
}
