import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A few small posters overlapping, the first in front, standing in for the shows behind a row or a number.
struct PosterFan: View {
    let shows: [ShowRef]
    var width = ShowsViewConstants.fannedPosterWidth

    var body: some View {
        HStack(spacing: -width * ShowsViewConstants.fannedOverlap) {
            ForEach(Array(shows.prefix(ShowsViewConstants.fannedPosters).enumerated()), id: \.element.id) { index, show in
                PosterImage(path: show.posterPath, size: .w154, compact: true)
                    .frame(width: width)
                    .overlay {
                        RoundedRectangle(cornerRadius: ShowsViewConstants.thumbnailCornerRadius, style: .continuous)
                            .stroke(Palette.card, lineWidth: ShowsViewConstants.fannedBorder)
                    }
                    .zIndex(-Double(index))
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    PosterFan(shows: [ShowRef(id: 1, name: "Severance", posterPath: nil), ShowRef(id: 2, name: "Andor", posterPath: nil)])
}
