import Foundation

/// A passkey on the member's account, as Settings lists it.
public nonisolated struct Passkey: Identifiable, Equatable, Sendable, Decodable {
    public let id: UUID
    /// The passkey's own name for itself, which iOS and password apps know it by.
    let credentialID: String
    /// Which app keeps it; unknown for the ones made before TV Box noted it.
    let keeperID: UUID?
    public let createdAt: Date
    public let lastUsedAt: Date?
    /// Whether it reaches the member's other devices.
    public let isSynced: Bool

    public init(id: UUID, credentialID: String, keeperID: UUID? = nil, createdAt: Date, lastUsedAt: Date? = nil, isSynced: Bool = true) {
        self.id = id
        self.credentialID = credentialID
        self.keeperID = keeperID
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.isSynced = isSynced
    }

    /// The password app that keeps it, by the name it goes by; nil for one that isn't known.
    public var keeper: String? {
        keeperID.flatMap { PasskeyKeepers.names[$0.uuidString.lowercased()] }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case credentialID = "credential_id"
        case keeperID = "aaguid"
        case createdAt = "created_at"
        case lastUsedAt = "last_used_at"
        case isSynced = "is_synced"
    }
}

/// Another way into the same account.
public nonisolated struct LinkedLogin: Hashable, Sendable, Decodable {
    public enum Provider: String, Sendable, Decodable {
        case apple, email
    }

    public let provider: Provider
    /// Where codes go, or the address Apple shared; nil when Apple shared none.
    public let email: String?

    public init(provider: Provider, email: String?) {
        self.provider = provider
        self.email = email
    }

    /// Whether Apple stands in for the member's own address.
    public var hidesEmail: Bool {
        provider == .apple && (email == nil || email?.hasSuffix(AuthConstants.appleRelayDomain) == true)
    }
}

/// The password apps people keep passkeys in, by the ID each puts in the ones it makes.
nonisolated enum PasskeyKeepers {
    // From github.com/passkeydeveloper/passkey-authenticator-aaguids, December 29, 2026.
    static let names = [
        "fbfc3007-154e-4ecc-8c0b-6e020557d7bd": "Apple Passwords",
        "dd4ec289-e01d-41c9-bb89-70fa845d4bf2": "Apple Passwords",
        "ea9b8d66-4d01-1d21-3ce4-b6b48cb575d4": "Google Password Manager",
        "adce0002-35bc-c60a-648b-0b25f1f05503": "Google Chrome",
        "771b48fd-d3d4-4f74-9232-fc157ab0507a": "Microsoft Edge",
        "d3452668-01fd-4c12-926c-83a4204853aa": "Microsoft Password Manager",
        "08987058-cadc-4b81-b6e1-30de50dcbe96": "Windows Hello",
        "9ddd1817-af5a-4672-a2b9-3e3dd95000a9": "Windows Hello",
        "6028b017-b1d4-4c02-b4b3-afcdafc96bb2": "Windows Hello",
        "bada5566-a7aa-401f-bd96-45619a55120d": "1Password",
        "d548826e-79b4-db40-a3d8-11116f7e8349": "Bitwarden",
        "531126d6-e717-415c-9320-3d9aa6981239": "Dashlane",
        "f3809540-7f14-49c1-a8b3-8f813b225541": "Enpass",
        "0ea242b4-43c4-4a1b-8b17-dd6d0b6baec6": "Keeper",
        "b78a0a55-6ef8-d246-a042-ba0f6d55050c": "LastPass",
        "b84e4048-15dc-4dd0-8640-f4f60813c8af": "NordPass",
        "50726f74-6f6e-5061-7373-50726f746f6e": "Proton Pass",
        "53414d53-554e-4700-0000-000000000000": "Samsung Pass"
    ]
}
