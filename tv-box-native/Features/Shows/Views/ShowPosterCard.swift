import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A poster with where it streams in its corner and the show's name and first year under it, read by VoiceOver as one item.
struct ShowPosterCard: View {
    let show: TmdbShowSummary
    var provider: ResolvedProvider?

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

#Preview {
    @Previewable @State var model = SearchModel(
        services: PreviewSamples.search,
        recents: RecentSearches(userID: PreviewSamples.user.id)
    )
    ScrollView {
        PosterGrid {
            ForEach(model.trending) { ShowPosterCard(show: $0) }
        }
    }
    .task { await model.loadTrending() }
}
