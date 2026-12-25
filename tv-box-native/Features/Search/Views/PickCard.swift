import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// One pick: its wide artwork with what makes it current in the corner, then its name, year and genres, and what ties it to the member.
struct PickCard: View {
    let pick: Pick
    let source: String
    let zoom: Namespace.ID

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            artwork
                .matchedTransitionSource(id: source, in: zoom)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(pick.show.name)
                    .textRole(.cardTitle)
                if !facts.isEmpty {
                    Text(verbatim: facts)
                        .textRole(.meta)
                }
                if let reason {
                    reason
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Palette.accent)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .showEntity(pick.id)
    }

    /// The show's backdrop, or its poster filling the same shape when there is none.
    private var artwork: some View {
        Palette.quietFill
            .aspectRatio(SearchViewConstants.pickAspectRatio, contentMode: .fit)
            .overlay {
                RemoteImage(url: artworkURL) {
                    Image(systemName: ShowsViewConstants.placeholderSymbol)
                        .font(.title)
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .clipShape(.rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                if let heat {
                    heat
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, Metrics.spacingXSmall)
                        .padding(.vertical, Metrics.spacingTiny)
                        .adaptiveGlass(in: .capsule)
                        .padding(Metrics.spacingXSmall)
                }
            }
    }

    private var artworkURL: URL? {
        TmdbImage.backdrop(pick.show.backdropPath, size: .w780) ?? TmdbImage.poster(pick.show.posterPath, size: .w500)
    }

    /// "#2 on Netflix", "Trending", "New on Hulu", or "New".
    private var heat: Label<Text, Image>? {
        switch pick.heat {
        case let .chart(place, service):
            Label("#\(place) on \(service)", systemImage: SearchViewConstants.Symbol.chart)
        case let .arriving(service):
            Label("New on \(service)", systemImage: SearchViewConstants.Symbol.new)
        case .trending:
            Label("Trending", systemImage: SearchViewConstants.Symbol.trending)
        case .new:
            Label("New", systemImage: SearchViewConstants.Symbol.new)
        case nil: nil
        }
    }

    private var facts: String {
        let year = pick.show.firstYear.map { String($0) }
        return ([year].compactMap(\.self) + pick.genres.prefix(SearchViewConstants.pickGenres)).joined(separator: " · ")
    }

    /// What the member did that led to it, never a guess at how they feel.
    private var reason: Text? {
        switch pick.link {
        case let .watched(show): Text("Because you watched \(show.name)")
        case let .asked(show): Text("More like \(show.name)")
        case let .genre(name): Text("Because you watch \(name)")
        case let .askedGenre(name): Text("You asked for more \(name)")
        case nil: nil
        }
    }
}

/// A pick's shape while the picks are on the way.
struct PickCardPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Palette.quietFill
                .aspectRatio(SearchViewConstants.pickAspectRatio, contentMode: .fit)
                .clipShape(.rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(verbatim: ShowsViewConstants.placeholderTitle)
                    .textRole(.cardTitle)
                Text(verbatim: ShowsViewConstants.placeholderTitle)
                    .textRole(.meta)
                Text(verbatim: ShowsViewConstants.placeholderTitle)
                    .textRole(.meta)
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    @Previewable @Namespace var zoom
    VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
        if let pick = picks.picks.first {
            PickCard(pick: pick, source: SearchViewConstants.picksSection, zoom: zoom)
        }
        PickCardPlaceholder()
    }
    .frame(width: SearchViewConstants.pickWidth)
    .task { await PreviewSamples.fill(picks, from: search) }
}
