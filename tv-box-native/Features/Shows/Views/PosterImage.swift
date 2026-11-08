import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show's poster at 2:3, with a TV glyph while it loads or when TMDB has none; compact posters are thumbnails in rows.
struct PosterImage: View {
    let path: String?
    var size: TmdbImage.Size = .w342
    var compact = false

    var body: some View {
        Palette.secondaryFill
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay {
                AsyncImage(url: TmdbImage.poster(path, size: size), transaction: Transaction(animation: .easeOut)) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: ShowsViewConstants.placeholderSymbol)
                            .font(compact ? .caption : .title)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }

    private var cornerRadius: CGFloat {
        compact ? ShowsViewConstants.thumbnailCornerRadius : ShowsViewConstants.posterCornerRadius
    }
}

#Preview {
    PosterImage(path: nil)
        .frame(width: ShowsViewConstants.gridMinimumWidth)
}
