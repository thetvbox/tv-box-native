import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show's poster at 2:3, with a TV glyph while it loads or when TMDB has none.
struct PosterImage: View {
    let path: String?
    var size: TmdbImage.Size = .w342

    var body: some View {
        Palette.secondaryFill
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay {
                AsyncImage(url: TmdbImage.poster(path, size: size), transaction: Transaction(animation: .easeOut)) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: ShowsViewConstants.placeholderSymbol)
                            .font(.title)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
            }
            .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

#Preview {
    PosterImage(path: nil)
        .frame(width: ShowsViewConstants.gridMinimumWidth)
}
