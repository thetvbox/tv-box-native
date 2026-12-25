import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// A person's picture, or their initials on a circle of their own colour, like Contacts; the circle doesn't grow with the text.
struct Monogram: View {
    let name: PersonName
    let size: CGFloat
    /// Off for the initials alone, whatever picture they have.
    var showsPicture = true
    @Environment(\.memberPictures) private var pictures

    var body: some View {
        initials
            .overlay {
                if showsPicture, let url = pictures?.url(of: name.username, path: name.avatarPath) {
                    RemoteImage(url: url).clipShape(.circle)
                }
            }
            .accessibilityHidden(true)
    }

    /// Also what shows while a picture loads.
    private var initials: some View {
        Canvas { context, canvas in
            let bounds = CGRect(origin: .zero, size: canvas)
            let natural = size * PeopleViewConstants.monogramFontRatio
            let width = context.resolve(lettering(size: natural)).measure(in: canvas).width
            let fit = min(bounds.width * PeopleViewConstants.monogramWidthRatio / width, 1)
            let initials = context.resolve(lettering(size: natural * fit))
            context.draw(initials, at: CGPoint(x: bounds.midX, y: bounds.midY))
        }
        .frame(width: size, height: size)
        .background(PersonTint.gradient(PersonTint.color(for: name.username)), in: .circle)
    }

    private func lettering(size: CGFloat) -> Text {
        Text(verbatim: name.initials)
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
    }
}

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

#Preview {
    Monogram(name: PersonName(PreviewSamples.user), size: PeopleViewConstants.rowMonogramSize)
}
