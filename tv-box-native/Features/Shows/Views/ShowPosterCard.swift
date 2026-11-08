import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A poster with the show's name and first year under it, read by VoiceOver as one item.
struct ShowPosterCard: View {
    let show: TmdbShowSummary

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterImage(path: show.posterPath)
            Text(show.name)
                .font(.footnote.weight(.semibold))
            if let year {
                Text(verbatim: year)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var year: String? {
        show.firstAirDate.map { String($0.prefix(ShowsViewConstants.yearLength)) }.flatMap { $0.isEmpty ? nil : $0 }
    }
}
