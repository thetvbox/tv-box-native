import Foundation

public nonisolated struct PasskeyChallenge: Equatable, Sendable {
    public let id: String
    public let challenge: Data

    public init(id: String, challenge: Data) {
        self.id = id
        self.challenge = challenge
    }
}

public nonisolated struct PasskeyAssertion: Equatable, Sendable {
    public let credentialID: Data
    public let clientDataJSON: Data
    public let authenticatorData: Data
    public let signature: Data
    public let userHandle: Data

    public init(credentialID: Data, clientDataJSON: Data, authenticatorData: Data, signature: Data, userHandle: Data) {
        self.credentialID = credentialID
        self.clientDataJSON = clientDataJSON
        self.authenticatorData = authenticatorData
        self.signature = signature
        self.userHandle = userHandle
    }
}

/// What iOS needs to make a new passkey for the signed-in member.
public nonisolated struct PasskeyRegistrationChallenge: Equatable, Sendable {
    public let challenge: Data
    public let userID: Data
    public let userName: String
    /// The member's passkeys already saved, so iOS doesn't make a second one in the same keychain.
    public let excludedCredentialIDs: [Data]

    public init(challenge: Data, userID: Data, userName: String, excludedCredentialIDs: [Data] = []) {
        self.challenge = challenge
        self.userID = userID
        self.userName = userName
        self.excludedCredentialIDs = excludedCredentialIDs
    }
}

/// The new passkey iOS made, for the server to check and keep.
public nonisolated struct PasskeyRegistration: Equatable, Sendable {
    public let credentialID: Data
    public let clientDataJSON: Data
    public let attestationObject: Data

    public init(credentialID: Data, clientDataJSON: Data, attestationObject: Data) {
        self.credentialID = credentialID
        self.clientDataJSON = clientDataJSON
        self.attestationObject = attestationObject
    }
}
