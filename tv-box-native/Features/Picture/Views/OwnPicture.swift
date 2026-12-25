import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxSocial

/// The member's own picture with a pencil on its corner, opening the sheet that changes it.
struct OwnPicture: View {
    let user: AppUser
    let size: CGFloat
    @State private var isChanging = false
    @Environment(\.memberPictures) private var pictures

    var body: some View {
        Button { isChanging = true } label: {
            Monogram(name: PersonName(user), size: size)
                .overlay(alignment: .bottomTrailing) { badge }
                .contentShape(.circle)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text("Change Profile Picture"))
        .accessibilityIdentifier(AccessibilityID.Picture.change)
        .sheet(isPresented: $isChanging) {
            if let pictures { PictureSheet(user: user, pictures: pictures) }
        }
    }

    private var badge: some View {
        let side = size * PictureViewConstants.badgeShare
        return Image(systemName: PictureViewConstants.Symbol.edit)
            .font(.system(size: side * PictureViewConstants.badgeSymbolShare, weight: .bold))
            .foregroundStyle(Palette.accent)
            .frame(width: side, height: side)
            .background(Palette.card, in: .circle)
            .overlay { Circle().strokeBorder(Palette.groupedBackground, lineWidth: PictureViewConstants.badgeRing) }
            .accessibilityHidden(true)
    }
}

#Preview {
    OwnPicture(user: PreviewSamples.user, size: PeopleViewConstants.headerMonogramSize)
}
