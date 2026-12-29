import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The member's own picture over Edit Photo, as in Contacts.
struct OwnPicture: View {
    let user: AppUser
    let onEdit: () -> Void

    var body: some View {
        Button(action: onEdit) {
            VStack(spacing: Metrics.spacingSmall) {
                Monogram(name: PersonName(user), size: PictureViewConstants.editedSize)
                Text("Edit Photo")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text("Edit Photo"))
        .accessibilityIdentifier(AccessibilityID.Picture.change)
    }
}

#Preview {
    OwnPicture(user: PreviewSamples.user) {}
}
