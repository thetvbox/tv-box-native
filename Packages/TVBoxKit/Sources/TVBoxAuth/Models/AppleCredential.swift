import AuthenticationServices
import Foundation

/// The parts of an Apple credential that sign-in needs.
public struct AppleCredential {
    let identityToken: Data?
    let fullName: PersonNameComponents?

    public init(identityToken: Data?, fullName: PersonNameComponents?) {
        self.identityToken = identityToken
        self.fullName = fullName
    }

    public init(_ authorization: ASAuthorization) {
        let credential = authorization.credential as? ASAuthorizationAppleIDCredential
        self.init(identityToken: credential?.identityToken, fullName: credential?.fullName)
    }
}
