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

nonisolated struct NewUserRow: Encodable {
    let email: String
    let username: String
    let authUserID: UUID
    let firstName: String?
    let lastName: String?
    let fullName: String?

    enum CodingKeys: String, CodingKey {
        case email, username
        case authUserID = "auth_user_id"
        case firstName = "first_name"
        case lastName = "last_name"
        case fullName = "full_name"
    }
}
