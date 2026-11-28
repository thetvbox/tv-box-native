import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// One show in progress as a row, like the TV app's Up Next: the episode's still with a progress bar, what's next, and a check.
struct UpNextRow: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    @ScaledMetric(relativeTo: .body) private var thumbnailWidth = HomeViewConstants.rowThumbnailWidth
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) {
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                    thumbnail
                    details
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(UpNextStatusLine.spoken(card))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
            if let episode = card.readyEpisode {
                UpNextMarkButton(card: card, episode: episode, size: HomeViewConstants.rowMarkSize, actions: actions)
            }
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .contextMenu {
            UpNextMenu(card: card, actions: actions)
        } preview: {
            UpNextPreview(card: card)
        }
        .motionSensitiveAnimation(.snappy, value: card.status)
    }

    private var thumbnail: some View {
        RemoteImage(url: imageURL) {
            Rectangle().fill(Palette.quietFill)
        }
        .aspectRatio(HomeViewConstants.stillAspectRatio, contentMode: .fit)
        .frame(width: typeSize.isAccessibilitySize ? nil : thumbnailWidth)
        .overlay(alignment: .bottom) { progressBar }
        .clipShape(.rect(cornerRadius: Metrics.posterCornerRadius, style: .continuous))
        .matchedTransitionSource(id: HomeViewConstants.cardZoom(card.id), in: zoom)
    }

    /// The share of the show watched as a thin bar along the still's bottom edge, like a part-played video.
    @ViewBuilder private var progressBar: some View {
        if let fraction = card.fractionWatched {
            GeometryReader { proxy in
                Capsule()
                    .fill(.white)
                    .frame(width: max(proxy.size.width * fraction, HomeViewConstants.progressMinimumWidth))
            }
            .frame(height: Metrics.progressCapsuleHeight)
            .background(.black.opacity(HomeViewConstants.progressTrackOpacity), in: .capsule)
            .padding(Metrics.spacingXSmall)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall) {
                Text(card.name)
                    .textRole(.rowTitle)
                    .lineLimit(1)
                if card.hasNewEpisode {
                    Badge(Text("New"))
                }
            }
            UpNextStatusLine(card: card)
                .textRole(.rowDetail)
                .lineLimit(typeSize.isAccessibilitySize ? nil : HomeViewConstants.statusLineLimit)
                .contentTransition(.numericText())
            if card.readyEpisode != nil, let left = card.episodesLeftInSeason, left > 0, let season = card.progress?.currentSeasonNumber {
                Text("Season \(season) · \(left) left")
                    .textRole(.meta)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The next episode's still, or the show's backdrop until the episode has one.
    private var imageURL: URL? {
        if let still = card.status?.episode?.stillPath { return TmdbImage.still(still, size: .w300) }
        return TmdbImage.backdrop(card.show?.backdropPath ?? card.posterPath, size: .w300)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            VStack {
                ForEach(model.cards) { card in
                    UpNextRow(card: card, zoom: zoom, actions: actions)
                }
            }
            .padding()
        }
    }
    .task { await model.load() }
}
