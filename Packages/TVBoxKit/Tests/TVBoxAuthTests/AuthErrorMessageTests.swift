import Foundation
import Supabase
import Testing
@testable import TVBoxAuth
import TVBoxCore

struct AuthErrorMessageTests {
    private func apiError(_ code: ErrorCode) -> AuthError {
        let url = URL(fileURLWithPath: "/")
        let response = HTTPURLResponse(url: url, statusCode: 400, httpVersion: nil, headerFields: nil) ?? HTTPURLResponse()
        return AuthError.api(message: "Supabase's own words", errorCode: code, underlyingData: Data(), underlyingResponse: response)
    }

    @Test func supabaseCodesBecomePlainAdvice() {
        #expect(AuthErrorMessage.message(for: apiError(.otpExpired)) == "That code is wrong or has expired. Check it, or send a new one.")
        #expect(AuthErrorMessage.message(for: apiError(.overEmailSendRateLimit)) == "Too many tries. Wait a minute, then try again.")
        #expect(AuthErrorMessage.message(for: apiError(.overRequestRateLimit)) == "Too many tries. Wait a minute, then try again.")
        let noSignIn = "There's no TV Box sign-in for that email yet. Ask the group for an invite."
        #expect(AuthErrorMessage.message(for: apiError(.signupDisabled)) == noSignIn)
        #expect(AuthErrorMessage.message(for: apiError(.validationFailed)) == "Check the email address and try again.")
        #expect(AuthErrorMessage.message(for: apiError(.userBanned)) == "This account can't sign in.")
    }

    @Test func anUnfamiliarCodeKeepsSupabasesMessage() {
        #expect(AuthErrorMessage.message(for: apiError(.conflict)) == apiError(.conflict).localizedDescription)
    }

    @Test func beingOfflineSaysSo() {
        #expect(AuthErrorMessage.message(for: URLError(.notConnectedToInternet)) == "You're offline. Check your connection and try again.")
        #expect(AuthErrorMessage.message(for: URLError(.badURL)) == URLError(.badURL).localizedDescription)
    }

    @Test func ourOwnErrorsKeepTheirWords() {
        #expect(AuthErrorMessage.message(for: AuthBackendError.invalidCode) == AuthBackendError.invalidCode.localizedDescription)
    }

    @Test func aUsernameTheDatabaseRefusesForItsWordingSaysSo() {
        let refused = PostgrestError(code: "23514", message: SupabaseSchema.objectionableText)
        #expect(AuthErrorMessage.message(for: refused) == "That username isn't allowed. Try another.")
    }
}
