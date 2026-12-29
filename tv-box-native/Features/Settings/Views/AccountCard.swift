import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of Settings, like the Apple Account row in iOS Settings: the member's picture, name, and username, opening Edit Profile.
struct AccountCard: View {
    let user: AppUser
    let onEdit: () -> Void

    var body: some View {
        Button(action: onEdit) {
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingMedium)) {
                Monogram(name: name, size: SettingsViewConstants.monogramSize)
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(name.full)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.primary)
                    Text(verbatim: "@\(user.username)")
                        .foregroundStyle(Palette.secondaryText)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Edit")
                    .foregroundStyle(Palette.accent)
            }
            .contentShape(.rect)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Edit Profile, \(name.full), @\(user.username)"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Settings.editProfile)
    }

    private var name: PersonName {
        PersonName(user)
    }
}

#Preview {
    List { AccountCard(user: PreviewSamples.user) {} }
}
