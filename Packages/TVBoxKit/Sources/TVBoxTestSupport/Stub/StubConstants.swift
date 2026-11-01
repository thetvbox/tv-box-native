import Foundation

/// Values shared by the HTTP stub types.
enum StubConstants {
    static let streamBufferSize = 4096
    static let hostSuffix = ".stub.test"
    static let apiKey = "stub-api-key"
    static let verifyPath = "/auth/v1/verify"
    static let otpCode = "123456"
    static let contentTypeHeader = "Content-Type"
    static let authorizationHeader = "Authorization"
    static let jsonContentType = "application/json"
}
