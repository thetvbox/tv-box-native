import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One episode like the TV app lists them: its still, number, name, and dates, with a check to mark it watched; tap for the rest.
struct EpisodeRow: View {
    let episode: TmdbEpisode
    let backdropPath: String?
    let watch: EpisodeWatched?
    let hasAired: Bool
    let airDate: String?
    let isNextUp: Bool
    let hidesSpoilers: Bool
    let stills: Namespace.ID
    let onToggle: () -> Void
    let onOpen: () -> Void
    @ScaledMetric(relativeTo: .body) private var stillWidth = ShowDetailViewConstants.stillWidth
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            Button(action: onOpen) { content }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Shows the episode"))
                .accessibilityIdentifier(
                    AccessibilityID.ShowDetail.episodeDetails(season: episode.seasonNumber, number: episode.episodeNumber)
                )
            check
        }
        .padding(.vertical, Metrics.spacingXSmall)
    }

    private var content: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
            EpisodeStill(episode: episode, backdropPath: backdropPath, isWatched: watch != nil, isHidden: hidesSpoilers)
                .frame(width: typeSize.isAccessibilitySize ? nil : stillWidth)
                .matchedTransitionSource(id: episode.key, in: stills)
            heading
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            if isNextUp {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall) {
                        number
                        Badge(Text("Up Next"))
                    }
                    VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                        Badge(Text("Up Next"))
                        number
                    }
                }
            } else {
                number
            }
            EpisodeName(name: episode.name, isHidden: hidesSpoilers)
                .font(TextRole.rowTitle.font)
                .foregroundStyle(hasAired ? Color.primary : Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let watch {
                EpisodeFormat.watchedLine(watch)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let line = details {
                line
                    .textRole(.meta)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var number: some View {
        Text("Episode \(episode.episodeNumber)")
            .textRole(.eyebrow)
    }

    /// "Aired Nov 5, 2026 · 50m", or whichever of the two is known.
    private var details: Text? {
        let air = EpisodeFormat.airLine(airDate, hasAired: hasAired)
        let length = episode.runtime.map(EpisodeFormat.shortLength(minutes:))
        switch (air, length) {
        case let (air?, length?): return Text("\(air) · \(length)")
        case let (air?, nil): return air
        case let (nil, length?): return Text(verbatim: length)
        case (nil, nil): return nil
        }
    }

    /// The watched check beside the row, like a reminder's circle; a clock for an episode still to air.
    private var check: some View {
        Button(action: onToggle) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(watch != nil ? Palette.accent : Palette.secondaryText)
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .disabled(!hasAired)
        .accessibilityLabel(Text("Episode \(episode.episodeNumber)"))
        .accessibilityValue(watch != nil ? Text("Watched") : Text("Not watched"))
        .accessibilityAddTraits(watch != nil ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.ShowDetail.episode(season: episode.seasonNumber, number: episode.episodeNumber))
    }

    private var symbol: String {
        if watch != nil { return ShowDetailViewConstants.Symbol.watched }
        return hasAired ? ShowDetailViewConstants.Symbol.unwatched : ShowDetailViewConstants.Symbol.notAired
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    @Previewable @Namespace var stills
    List {
        ForEach(model.selectedSeasonDetail?.episodes ?? []) { episode in
            EpisodeRow(
                episode: episode,
                backdropPath: model.show?.backdropPath,
                watch: model.watches[episode.key],
                hasAired: model.hasAired(episode),
                airDate: model.airDate(of: episode),
                isNextUp: episode.key == model.nextUp?.key,
                hidesSpoilers: false,
                stills: stills
            ) {} onOpen: {}
        }
    }
    .listStyle(.plain)
    .task { await model.load() }
}
