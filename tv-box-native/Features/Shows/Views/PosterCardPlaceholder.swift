import SwiftUI
import TVBoxDesignSystem

/// A poster card's shape while its show is on the way, the same size as the card that takes its place.
struct PosterCardPlaceholder: View {
    var titleLines = ShowsViewConstants.shelfTitleLines

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Palette.quietFill
                .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
                .alignmentGuide(.posterBottom) { $0[.bottom] }
            Text(verbatim: ShowsViewConstants.placeholderTitle)
                .font(.footnote.weight(.semibold))
                .lineLimit(titleLines, reservesSpace: true)
            Text(verbatim: ShowsViewConstants.placeholderYear)
                .font(.caption)
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

#Preview {
    PosterCardPlaceholder()
        .frame(width: ShowsViewConstants.gridMinimumWidth)
        .placeholderBreathing()
}
