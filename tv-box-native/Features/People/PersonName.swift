import Foundation
import TVBoxCore
import TVBoxData

/// A person's names and picture, the names formatted the way the system formats names.
struct PersonName: Equatable {
    let firstName: String?
    let lastName: String?
    let displayName: String?
    let username: String
    /// Where the row this came from says their picture is.
    var avatarPath: String?

    init(_ user: AppUser) {
        firstName = user.firstName
        lastName = user.lastName
        displayName = user.displayName
        username = user.username
        avatarPath = user.avatarPath
    }

    /// Someone known only by username, like the person a notification is from.
    init(username: String) {
        firstName = nil
        lastName = nil
        displayName = nil
        self.username = username
    }

    init(_ member: Member) {
        firstName = member.firstName
        lastName = member.lastName
        displayName = member.displayName
        username = member.username
        avatarPath = member.avatarPath
    }

    private var components: PersonNameComponents {
        var name = PersonNameComponents()
        name.givenName = firstName
        name.familyName = lastName
        name.nickname = displayName
        return name
    }

    /// "Jordan Lee", or the username when there are no names.
    var full: String {
        let formatted = components.formatted(.name(style: .medium))
        return formatted.isEmpty ? username : formatted
    }

    /// "TR", or the username's first letter when there are no names.
    var initials: String {
        let formatted = components.formatted(.name(style: .abbreviated))
        return formatted.isEmpty ? String(username.prefix(1)).uppercased() : formatted
    }
}
