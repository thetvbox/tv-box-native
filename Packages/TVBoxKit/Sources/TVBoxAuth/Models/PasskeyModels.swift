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
