import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of Settings, like the Apple Account row in iOS Settings: a monogram, the member's name, and their username.
struct AccountHeader: View {
    let user: AppUser
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Metrics.spacingSmall))
            : AnyLayout(HStackLayout(spacing: Metrics.spacingMedium))
        layout {
            Text(verbatim: initials)
                .font(.title2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(SettingsViewConstants.monogramMinimumScale)
                .padding(Metrics.spacingXSmall)
                .foregroundStyle(.white)
                .frame(width: SettingsViewConstants.monogramSize, height: SettingsViewConstants.monogramSize)
                .background(Palette.prominentFill.gradient, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(fullName)
                    .font(.title3.weight(.semibold))
                Text(verbatim: "@\(user.username)")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var components: PersonNameComponents {
        var name = PersonNameComponents()
        name.givenName = user.firstName
        name.familyName = user.lastName
        name.nickname = user.displayName
        return name
    }

    private var fullName: String {
        let formatted = components.formatted(.name(style: .medium))
        return formatted.isEmpty ? user.nameForDisplay : formatted
    }

    private var initials: String {
        let formatted = components.formatted(.name(style: .abbreviated))
        return formatted.isEmpty ? String(user.username.prefix(1)).uppercased() : formatted
    }
}

#Preview {
    List { AccountHeader(user: AppUser.sample()) }
}
