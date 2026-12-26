import Foundation
import TVBoxOnboarding

/// A new member's account: a username, the name their sign-in shared, and the birthday that confirms their age.
public nonisolated struct NewAccount: Equatable, Sendable {
    public let username: String
    public let names: ProfileNames
    public let birthday: Date

    public init(username: String, names: ProfileNames, birthday: Date) {
        self.username = username
        self.names = names
        self.birthday = birthday
    }
}
