import Testing
@testable import TVBoxAuth

struct AuthConstantsTests {
    @Test(arguments: ["abc", "jordan_k", "A1_b2", "a2345678901234567890"])
    func acceptsValidUsernames(_ username: String) {
        #expect(AuthConstants.isValidUsername(username))
    }

    @Test(arguments: ["", "ab", "a!c", "has space", "a23456789012345678901", "émile"])
    func rejectsInvalidUsernames(_ username: String) {
        #expect(!AuthConstants.isValidUsername(username))
    }

    @Test(arguments: ["a@b.co", "first.last@example.com"])
    func acceptsValidEmails(_ email: String) {
        #expect(AuthConstants.isValidEmail(email))
    }

    @Test func anAddressIsTrimmedAndLowercased() {
        #expect(AuthConstants.normalizedEmail("  Ada@Example.COM \n") == "ada@example.com")
        #expect(AuthConstants.isValidEmail(" ada@example.com "))
    }

    @Test(arguments: ["", "no-at-sign", "a@b", "a b@c.de"])
    func rejectsInvalidEmails(_ email: String) {
        #expect(!AuthConstants.isValidEmail(email))
    }

    @Test(arguments: [("123456", "123456"), ("123 456", "123456"), ("12a3b4", "1234"), ("1234567890", "123456"), ("", "")])
    func sanitizesPastedCodes(input: String, expected: String) {
        #expect(AuthConstants.sanitizedCode(input) == expected)
    }
}
