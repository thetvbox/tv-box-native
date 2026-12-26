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

#Preview {
    Monogram(name: PersonName(PreviewSamples.user), size: PeopleViewConstants.rowMonogramSize)
}
