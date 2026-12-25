import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of Settings, like the Apple Account row in iOS Settings: the member's picture to change, their name, and username.
struct AccountHeader: View {
    let user: AppUser

    var body: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingMedium)) {
            OwnPicture(user: user, size: SettingsViewConstants.monogramSize)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(name.full)
                    .font(.title3.weight(.semibold))
                Text(verbatim: "@\(user.username)")
                    .foregroundStyle(Palette.secondaryText)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var name: PersonName {
        PersonName(user)
    }
}

#Preview {
    List { AccountHeader(user: PreviewSamples.user) }
}
