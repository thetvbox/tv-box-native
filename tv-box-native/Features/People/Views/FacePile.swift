import SwiftUI
import TVBoxDesignSystem

/// A few people's faces tucked under one another.
struct FacePile: View {
    let names: [PersonName]
    let size: CGFloat

    var body: some View {
        HStack(spacing: -size * PeopleViewConstants.pileOverlap) {
            ForEach(names.prefix(PeopleViewConstants.piledFaces), id: \.username) { name in
                Monogram(name: name, size: size)
                    .overlay { Circle().strokeBorder(.background, lineWidth: PeopleViewConstants.pileRing) }
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    FacePile(names: ["ada", "grace", "linus"].map { PersonName(username: $0) }, size: PeopleViewConstants.pileFaceSize)
}
