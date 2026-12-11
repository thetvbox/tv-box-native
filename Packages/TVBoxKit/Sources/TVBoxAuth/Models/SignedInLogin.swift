import Foundation

/// The sign-in a new member just used, so setup can say which one it is and fill in a name Apple shared.
public nonisolated struct SignedInLogin: Equatable, Sendable {
    /// Nil when Sign in with Apple kept the email private.
    public let email: String?
    public let firstName: String?
    public let lastName: String?

    public init(email: String?, firstName: String? = nil, lastName: String? = nil) {
        self.email = email
        self.firstName = firstName
        self.lastName = lastName
    }
}
