import CryptoKit
import Foundation

/// Generates and hashes a nonce for Sign in with Apple replay protection.
public nonisolated enum CryptoNonce {
    public static func randomNonceString(length: Int) -> String {
        precondition(length > 0)
        let charset = CoreConstants.nonceCharset
        var result = ""

        while result.count < length {
            // Draw random bytes and keep the ones that index the charset.
            for byte in randomBytes(count: CoreConstants.nonceRandomBatchSize) where byte < charset.count && result.count < length {
                result.append(charset[Int(byte)])
            }
        }
        return result
    }

    public static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: CoreConstants.hexByteFormat, $0) }.joined()
    }

    private static func randomBytes(count: Int) -> [UInt8] {
        (0..<count).map { _ in UInt8.random(in: .min ... .max) }
    }
}
