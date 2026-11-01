import Foundation

/// A request received by a `StubServer`, kept for assertions.
public struct RecordedRequest: Sendable {
    public let method: String
    public let path: String
    public let query: String
    public let body: String
    public let authorization: String

    /// The query string with percent-escapes removed, for readable assertions.
    public var decodedQuery: String {
        query.removingPercentEncoding ?? query
    }

    init(_ request: URLRequest) {
        method = request.httpMethod ?? ""
        path = request.url?.path ?? ""
        query = request.url?.query ?? ""
        body = String(bytes: Self.bodyData(of: request), encoding: .utf8) ?? ""
        authorization = request.value(forHTTPHeaderField: StubConstants.authorizationHeader) ?? ""
    }

    private static func bodyData(of request: URLRequest) -> Data {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }

        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: StubConstants.streamBufferSize)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}
