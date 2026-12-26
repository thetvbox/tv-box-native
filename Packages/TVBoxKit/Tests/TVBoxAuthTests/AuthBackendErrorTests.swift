import Testing
@testable import TVBoxAuth

struct AuthBackendErrorTests {
    @Test(arguments: [
        AuthBackendError.notConfigured,
        .usernameTaken,
        .emailAlreadyRegistered,
        .invalidUsername,
        .invalidCode,
        .alreadySignedInWithEmail,
        .noAccountWithEmail
    ])
    func everyCaseHasAUserFacingMessage(_ error: AuthBackendError) {
        #expect(error.errorDescription?.isEmpty == false)
    }
}
