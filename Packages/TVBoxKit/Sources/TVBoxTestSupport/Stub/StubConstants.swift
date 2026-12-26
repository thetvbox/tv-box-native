import Foundation

enum StubConstants {
    static let streamBufferSize = 4096
    static let hostSuffix = ".stub.test"
    static let apiKey = "stub-api-key"
    static let verifyPath = "/auth/v1/verify"
    static let otpCode = "123456"
    static let contentTypeHeader = "Content-Type"
    static let authorizationHeader = "Authorization"
    static let jsonContentType = "application/json"
    static let serverError = 500
    static let clockStart: TimeInterval = 1_000_000
}
