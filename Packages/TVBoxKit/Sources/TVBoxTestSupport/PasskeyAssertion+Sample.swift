import Foundation
import TVBoxAuth

public extension PasskeyAssertion {
    /// What a passkey hands back, each part told apart by its text.
    static let sample = PasskeyAssertion(
        credentialID: Data("credential".utf8),
        clientDataJSON: Data("client".utf8),
        authenticatorData: Data("authenticator".utf8),
        signature: Data("signature".utf8),
        userHandle: Data("user".utf8)
    )
}
