import Foundation
import TVBoxCore

nonisolated struct EmptyBody: Encodable {}
nonisolated struct EmptyResponse: Decodable {}

nonisolated struct PasskeyOptionsResponse: Decodable {
    struct Options: Decodable {
        let challenge: String
    }

    let options: Options
    let challengeID: String

    enum CodingKeys: String, CodingKey {
        case options
        case challengeID = "challenge_id"
    }
}

nonisolated struct SessionTokens: Decodable {
    let accessToken: String
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
    }
}

nonisolated struct PasskeyVerifyBody: Encodable {
    let challengeID: String
    let response: PasskeyAssertionPayload

    enum CodingKeys: String, CodingKey {
        case challengeID = "challenge_id"
        case response
    }
}

/// The WebAuthn `PublicKeyCredential` JSON shape `@simplewebauthn/server` expects.
nonisolated struct PasskeyAssertionPayload: Encodable {
    struct Response: Encodable {
        let clientDataJSON: String
        let authenticatorData: String
        let signature: String
        let userHandle: String
    }

    let id: String
    let rawId: String
    let type = AuthConstants.publicKeyCredentialType
    let response: Response
    let clientExtensionResults: [String: String] = [:]

    init(_ assertion: PasskeyAssertion) {
        id = assertion.credentialID.base64URLEncodedString
        rawId = id
        response = Response(
            clientDataJSON: assertion.clientDataJSON.base64URLEncodedString,
            authenticatorData: assertion.authenticatorData.base64URLEncodedString,
            signature: assertion.signature.base64URLEncodedString,
            userHandle: assertion.userHandle.base64URLEncodedString
        )
    }
}

/// Who the new passkey is for, as the registration options name them.
nonisolated struct PasskeyUserEntity: Decodable {
    let id: String
    let name: String
}

nonisolated struct PasskeyRegistrationOptionsResponse: Decodable {
    struct Options: Decodable {
        let challenge: String
        let user: PasskeyUserEntity
        let excludeCredentials: [ExcludedCredential]?
    }

    struct ExcludedCredential: Decodable {
        let id: String
    }

    let options: Options
}

nonisolated struct PasskeyRegistrationBody: Encodable {
    let response: PasskeyRegistrationPayload
}

/// The WebAuthn registration `PublicKeyCredential` JSON shape `@simplewebauthn/server` expects.
nonisolated struct PasskeyRegistrationPayload: Encodable {
    struct Response: Encodable {
        let clientDataJSON: String
        let attestationObject: String
        let transports: [String]
    }

    let id: String
    let rawId: String
    let type = AuthConstants.publicKeyCredentialType
    let authenticatorAttachment = AuthConstants.platformAttachment
    let response: Response
    let clientExtensionResults: [String: String] = [:]

    init(_ registration: PasskeyRegistration) {
        id = registration.credentialID.base64URLEncodedString
        rawId = id
        response = Response(
            clientDataJSON: registration.clientDataJSON.base64URLEncodedString,
            attestationObject: registration.attestationObject.base64URLEncodedString,
            transports: AuthConstants.passkeyTransports
        )
    }
}

/// The word the delete-account function needs, so only a confirmed delete reaches it.
nonisolated struct DeleteAccountBody: Encodable {
    let confirm = AuthConstants.deleteConfirmation
}

nonisolated struct NewUserRow: Encodable {
    let id: UUID
    let email: String
    let username: String
    let authUserID: UUID
    let firstName: String
    let lastName: String
    let fullName: String
    let preferredName: String?

    enum CodingKeys: String, CodingKey {
        case id, email, username
        case preferredName = "preferred_name"
        case authUserID = "auth_user_id"
        case firstName = "first_name"
        case lastName = "last_name"
        case fullName = "full_name"
    }
}
