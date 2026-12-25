import SwiftUI
import TVBoxDesignSystem

/// A show's poster with its whole name under it, the one poster tile Home uses for caught-up and saved shows alike.
struct HomePoster: View {
    let id: Int
    let path: String?
    let name: String

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            PosterImage(path: path)
            Text(name)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .showEntity(id)
    }
}

#Preview {
    HomePoster(id: 0, path: nil, name: "Slow Horses")
        .frame(width: ShowsViewConstants.gridMinimumWidth)
}
