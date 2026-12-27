import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A poster with where it streams in its corner and the show's name and first year under it, read by VoiceOver as one item.
struct ShowPosterCard: View {
    let show: TmdbShowSummary
    var provider: ResolvedProvider?
    /// On a shelf every card keeps room for the same lines, so shows landing never move it; in a grid a name wraps freely.
    var onShelf = false
    /// What someone a search named did on it, such as "as Laura Cameron".
    var role: String?
    /// Whether it's among the shows being picked.
    var isChosen = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterImage(path: show.posterPath)
                .overlay(alignment: .bottomTrailing) {
                    if let provider {
                        ProviderBadge(provider: provider)
                            .padding(ShowsViewConstants.badgeInset)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .motionSensitiveAnimation(.snappy, value: provider?.name)
                .chosenMark(isChosen, in: .rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
                .posterBottomGuide()
            ZStack(alignment: .topLeading) {
                if onShelf { PosterCardWords().hidden() }
                words
            }
        }
        .accessibilityElement(children: .combine)
        .showEntity(show.id)
    }

    /// The name whole, then the year right under it however short the name is.
    private var words: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(show.name)
                .font(.footnote.weight(.semibold))
                .lineLimit(onShelf ? ShowsViewConstants.shelfTitleLines : nil)
                .minimumScaleFactor(onShelf ? ShowsViewConstants.shelfTitleMinimumScale : 1)
                .multilineTextAlignment(.leading)
            if let year {
                Text(verbatim: year)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            if let role {
                Text(role)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var year: String? {
        show.firstYear.map(String.init)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    ScrollView {
        PosterGrid {
            ForEach(model.trending) { ShowPosterCard(show: $0) }
        }
    }
    .task { await model.loadTrending() }
}
