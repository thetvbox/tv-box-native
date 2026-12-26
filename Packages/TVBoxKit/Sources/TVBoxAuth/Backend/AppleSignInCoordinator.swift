import AuthenticationServices
import Foundation
import TVBoxCore

/// What the backend needs to exchange an Apple credential for a session.
struct AppleSignInPayload {
    let idToken: String
    let rawNonce: String
    let fullName: PersonNameComponents?
}

enum AppleSignInError: LocalizedError {
    case missingIdentityToken

    var errorDescription: String? {
        String(localized: "Apple didn't return a usable identity token.", bundle: .module)
    }
}

/// Owns the nonce for one Apple sign-in attempt and turns the system result into a backend payload.
struct AppleSignInCoordinator {
    private var pendingNonce: String?

    mutating func prepare(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = CryptoNonce.randomNonceString(length: AuthConstants.appleNonceLength)
        pendingNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = CryptoNonce.sha256(nonce)
    }

    /// Builds the backend payload, or nil when there is no sign-in to complete.
    mutating func payload(from result: Result<AppleCredential, Error>) throws -> AppleSignInPayload? {
        guard let nonce = pendingNonce else { return nil }
        pendingNonce = nil

        switch result {
        case .failure(let error as ASAuthorizationError) where error.code == .canceled:
            return nil
        case .failure(let error):
            throw error
        case .success(let credential):
            guard
                let tokenData = credential.identityToken,
                let idToken = String(data: tokenData, encoding: .utf8)
            else { throw AppleSignInError.missingIdentityToken }
            return AppleSignInPayload(idToken: idToken, rawNonce: nonce, fullName: credential.fullName)
        }
    }
}
