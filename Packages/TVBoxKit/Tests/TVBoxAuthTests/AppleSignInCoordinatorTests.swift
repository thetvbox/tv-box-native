import AuthenticationServices
import Foundation
import Testing
import TVBoxTestSupport
@testable import TVBoxAuth

@MainActor
struct AppleSignInCoordinatorTests {
    private static let hashedNonceLength = 64

    @Test func resultWithoutAPreparedRequestIsIgnored() throws {
        var coordinator = AppleSignInCoordinator()
        #expect(try coordinator.payload(from: .failure(TestError())) == nil)
    }

    @Test func cancelledSheetIsSilent() throws {
        var coordinator = AppleSignInCoordinator()
        coordinator.prepare(ASAuthorizationAppleIDProvider().createRequest())
        #expect(try coordinator.payload(from: .failure(ASAuthorizationError(.canceled))) == nil)
    }

    @Test func otherFailuresAreThrown() {
        var coordinator = AppleSignInCoordinator()
        coordinator.prepare(ASAuthorizationAppleIDProvider().createRequest())
        #expect(throws: TestError.self) { try coordinator.payload(from: .failure(TestError())) }
    }

    @Test func preparingSetsScopesAndAHashedNonce() {
        var coordinator = AppleSignInCoordinator()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        coordinator.prepare(request)
        #expect(request.requestedScopes == [.fullName, .email])
        #expect(request.nonce?.count == Self.hashedNonceLength)
    }

    @Test func aCredentialWithATokenBecomesAPayload() throws {
        var coordinator = AppleSignInCoordinator()
        coordinator.prepare(ASAuthorizationAppleIDProvider().createRequest())
        var name = PersonNameComponents()
        name.givenName = "Ada"

        let credential = AppleCredential(identityToken: Data("token".utf8), fullName: name)
        let result = try coordinator.payload(from: .success(credential))
        let payload = try #require(result)

        #expect(payload.idToken == "token")
        #expect(payload.fullName?.givenName == "Ada")
        #expect(!payload.rawNonce.isEmpty)
    }

    @Test func aCredentialWithoutATokenIsRejected() {
        var coordinator = AppleSignInCoordinator()
        coordinator.prepare(ASAuthorizationAppleIDProvider().createRequest())
        let credential = AppleCredential(identityToken: nil, fullName: nil)
        #expect(throws: AppleSignInError.self) { try coordinator.payload(from: .success(credential)) }
    }

    @Test func theMissingTokenErrorHasAMessage() {
        #expect(AppleSignInError.missingIdentityToken.errorDescription?.isEmpty == false)
    }

    @Test func eachResultIsConsumedOnce() throws {
        var coordinator = AppleSignInCoordinator()
        coordinator.prepare(ASAuthorizationAppleIDProvider().createRequest())
        _ = try? coordinator.payload(from: .failure(TestError()))
        #expect(try coordinator.payload(from: .failure(TestError())) == nil)
    }
}
