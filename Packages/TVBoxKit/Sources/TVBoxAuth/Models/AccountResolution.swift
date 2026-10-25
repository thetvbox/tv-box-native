import Foundation
import TVBoxCore

/// The account a session resolves to.
public nonisolated enum AccountResolution: Equatable, Sendable {
    case signedOut
    case needsAccount
    case account(AppUser)
}
