import Foundation

public struct TestError: LocalizedError {
    public init() {}

    public var errorDescription: String? { "boom" }
}
