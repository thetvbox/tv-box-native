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

    /// What `AuthModel` calls with the server's challenge to have iOS sign in with a passkey.
    static func assertion(
        using controller: AuthorizationController,
        onlySaved: Bool = false
    ) -> (PasskeyChallenge) async throws -> PasskeyAssertion {
        { challenge in try await assertion(for: challenge, using: controller, onlySaved: onlySaved) }
    }

    /// What `AccountSettingsModel` calls with the server's challenge to have iOS make a passkey.
    static func registration(
        using controller: AuthorizationController
    ) -> (PasskeyRegistrationChallenge) async throws -> PasskeyRegistration {
        { challenge in try await registration(for: challenge, using: controller) }
    }

    /// With `onlySaved`, iOS shows its passkey sheet only if this device already has a TV Box passkey, and fails quietly otherwise.
    private static func assertion(
        for challenge: PasskeyChallenge,
        using controller: AuthorizationController,
        onlySaved: Bool = false
    ) async throws -> PasskeyAssertion {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: AuthConstants.relyingPartyID)
        let request = provider.createCredentialAssertionRequest(challenge: challenge.challenge)

        let result = try await controller.performRequest(request, options: onlySaved ? .preferImmediatelyAvailableCredentials : [])
        guard case .passkeyAssertion(let credential) = result else { throw PasskeyError.unexpectedCredential }

        return PasskeyAssertion(
            credentialID: credential.credentialID,
            clientDataJSON: credential.rawClientDataJSON,
            authenticatorData: credential.rawAuthenticatorData,
            signature: credential.signature,
            userHandle: credential.userID
        )
    }

    /// Has iOS make a new passkey for the signed-in member, saved to their iCloud Keychain.
    private static func registration(
        for challenge: PasskeyRegistrationChallenge,
        using controller: AuthorizationController
    ) async throws -> PasskeyRegistration {
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: AuthConstants.relyingPartyID)
        let request = provider.createCredentialRegistrationRequest(
            challenge: challenge.challenge,
            name: challenge.userName,
            userID: challenge.userID
        )
        request.excludedCredentials = challenge.excludedCredentialIDs.map {
            ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0)
        }

        let result = try await controller.performRequest(request)
        guard case .passkeyRegistration(let credential) = result, let attestation = credential.rawAttestationObject else {
            throw PasskeyError.unexpectedCredential
        }

        return PasskeyRegistration(
            credentialID: credential.credentialID,
            clientDataJSON: credential.rawClientDataJSON,
            attestationObject: attestation
        )
    }
}
