import Testing
@testable import TVBoxAuth

struct AuthBackendErrorTests {
    @Test(arguments: [
        AuthBackendError.notConfigured,
        .usernameTaken,
        .emailAlreadyRegistered,
        .invalidUsername,
        .invalidCode
    ])
    func everyCaseHasAUserFacingMessage(_ error: AuthBackendError) {
        #expect(error.errorDescription?.isEmpty == false)
    }
}
