import AuthenticationServices
import Foundation
import TVBoxAuth

/// Tells the member's password app what changed about their TV Box passkeys, so it never offers one that no longer works.
enum PasskeySignals {
    /// The passkeys that still sign this member in; the app drops any other it holds for them.
    static func stillWorking(_ credentialIDs: [Data], for userID: UUID) async {
        guard #available(iOS 26, *) else { return }
        try? await ASCredentialUpdater().reportAllAcceptedPublicKeyCredentials(
            relyingPartyIdentifier: AuthConstants.relyingPartyID, userHandle: handle(of: userID), acceptedCredentialIDs: credentialIDs
        )
    }

    /// The username the member goes by now, which the app shows beside the passkey.
    static func renamed(_ userID: UUID, to username: String) async {
        guard #available(iOS 26, *) else { return }
        try? await ASCredentialUpdater().reportPublicKeyCredentialUpdate(
            relyingPartyIdentifier: AuthConstants.relyingPartyID, userHandle: handle(of: userID), newName: username
        )
    }

    /// The account's ID as its 16 bytes, as the server put it in each passkey.
    private static func handle(of userID: UUID) -> Data {
        withUnsafeBytes(of: userID.uuid) { Data($0) }
    }
}
