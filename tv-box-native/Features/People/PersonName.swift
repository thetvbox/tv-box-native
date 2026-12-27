import Foundation
import TVBoxCore
import TVBoxData

/// A person's names and picture, the names formatted the way the system formats names; a display name is only for Home's greeting.
struct PersonName: Equatable {
    let firstName: String?
    let lastName: String?
    let username: String
    /// Where the row this came from says their picture is.
    var avatarPath: String?

    init(_ user: AppUser) {
        firstName = user.firstName
        lastName = user.lastName
        username = user.username
        avatarPath = user.avatarPath
    }

    /// Someone known only by username, like the person a notification is from.
    init(username: String) {
        firstName = nil
        lastName = nil
        self.username = username
    }

    init(_ member: Member) {
        firstName = member.firstName
        lastName = member.lastName
        username = member.username
        avatarPath = member.avatarPath
    }

    private var components: PersonNameComponents {
        var name = PersonNameComponents()
        name.givenName = firstName
        name.familyName = lastName
        return name
    }

    /// "Jordan Lee", or the username when there are no names.
    var full: String {
        let formatted = components.formatted(.name(style: .medium))
        return formatted.isEmpty ? username : formatted
    }

    /// "Jordan", or the username without a first name, for a small space under a picture.
    var short: String {
        let first = firstName?.trimmed ?? ""
        return first.isEmpty ? username : first
    }

    /// "TR", or the username's first letter when there are no names.
    var initials: String {
        Initials.of(first: firstName, last: lastName, username: username)
    }
}
