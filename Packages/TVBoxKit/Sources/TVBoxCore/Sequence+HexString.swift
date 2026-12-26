import Foundation

public extension Sequence where Element == UInt8 {
    /// The bytes as two lowercase hexadecimal digits each.
    nonisolated var hexString: String {
        map { String(format: CoreConstants.hexByteFormat, $0) }.joined()
    }
}
