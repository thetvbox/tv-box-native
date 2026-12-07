import Foundation

/// Everything a new member gives on the one setup screen: a username, their name, and the birthday that confirms their age.
public nonisolated struct NewAccount: Equatable, Sendable {
    public let username: String
    public let firstName: String
    public let lastName: String
    public let displayName: String?
    public let birthday: Date

    public init(username: String, firstName: String, lastName: String, displayName: String?, birthday: Date) {
        self.username = username
        self.firstName = firstName
        self.lastName = lastName
        self.displayName = displayName
        self.birthday = birthday
    }
}
