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
            Monogram(name: name, size: SettingsViewConstants.monogramSize)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(name.full)
                    .font(.title3.weight(.semibold))
                Text(verbatim: "@\(user.username)")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var name: PersonName {
        PersonName(user)
    }
}

#Preview {
    List { AccountHeader(user: AppUser.sample()) }
}
