import AuthenticationServices
import Foundation
import SwiftUI
import TVBoxAuth

/// Turns a server challenge into a platform passkey assertion using the SwiftUI `AuthorizationController`.
enum PasskeyAuthorizer {
    enum PasskeyError: LocalizedError {
        case unexpectedCredential

        var errorDescription: String? {
            String(localized: "Couldn't use that passkey. Try again or sign in another way.")
        }
    }

    static func assertion(for challenge: PasskeyChallenge, using controller: AuthorizationController) async throws -> PasskeyAssertion {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: AuthConstants.relyingPartyID)
        let request = provider.createCredentialAssertionRequest(challenge: challenge.challenge)

        let result = try await controller.performRequest(request)
        guard case .passkeyAssertion(let credential) = result else { throw PasskeyError.unexpectedCredential }

        return PasskeyAssertion(
            credentialID: credential.credentialID,
            clientDataJSON: credential.rawClientDataJSON,
            authenticatorData: credential.rawAuthenticatorData,
            signature: credential.signature,
            userHandle: credential.userID
        )
    }
}
