import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// A person's initials on a filled circle, like Contacts; past the largest standard text size they stop growing, as the circle doesn't.
struct Monogram: View {
    let name: PersonName
    let size: CGFloat
    var textStyle = Font.TextStyle.title2

    var body: some View {
        Text(verbatim: name.initials)
            .font(.system(textStyle, design: .rounded, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(PeopleViewConstants.monogramMinimumScale)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .padding(size * PeopleViewConstants.monogramPaddingRatio)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Palette.prominentFill, in: .circle)
            .accessibilityHidden(true)
    }
}

/// A person's names, formatted the way the system formats names.
struct PersonName: Equatable {
    let firstName: String?
    let lastName: String?
    let displayName: String?
    let username: String

    init(_ user: AppUser) {
        firstName = user.firstName
        lastName = user.lastName
        displayName = user.displayName
        username = user.username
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

#Preview {
    Monogram(name: PersonName(PreviewSamples.user), size: PeopleViewConstants.rowMonogramSize)
}
