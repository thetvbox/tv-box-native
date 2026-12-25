import SwiftUI
import TVBoxDesignSystem

/// A poster card's shape while its show is on the way, the same size as the card that takes its place.
struct PosterCardPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Palette.quietFill
                .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
                .posterBottomGuide()
            PosterCardWords()
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

/// The room a card on a shelf keeps for a show's name and year.
struct PosterCardWords: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(verbatim: ShowsViewConstants.placeholderTitle)
                .font(.footnote.weight(.semibold))
                .lineLimit(ShowsViewConstants.shelfTitleLines, reservesSpace: true)
            Text(verbatim: ShowsViewConstants.placeholderYear)
                .font(.caption)
        }
    }
}

#Preview {
    PosterCardPlaceholder()
        .frame(width: ShowsViewConstants.gridMinimumWidth)
        .placeholderBreathing()
}
