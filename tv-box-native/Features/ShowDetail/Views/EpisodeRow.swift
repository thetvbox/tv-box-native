import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One episode like the TV app lists them: its still, number, name, dates, and a few lines of synopsis, with a check to mark it watched.
struct EpisodeRow: View {
    let episode: TmdbEpisode
    let backdropPath: String?
    let watch: EpisodeWatched?
    let hasAired: Bool
    let airDate: String?
    var isNextUp = false
    var hidesSpoilers = false
    let stills: Namespace.ID
    let onToggle: () -> Void
    let onOpen: () -> Void
    @ScaledMetric(relativeTo: .body) private var stillWidth = ShowDetailViewConstants.stillWidth
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingXSmall) {
            Button(action: onOpen) { content }
                .accessibilityHint(hidesSpoilers ? Text("Shows the still and synopsis") : Text("Shows the episode"))
                .accessibilityIdentifier(
                    AccessibilityID.ShowDetail.episodeDetails(season: episode.seasonNumber, number: episode.episodeNumber)
                )
            check
        }
        .padding(.vertical, Metrics.spacingSmall)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            AdaptiveStack(regular: HStackLayout(alignment: .top, spacing: Metrics.spacingSmall)) {
                EpisodeStill(episode: episode, backdropPath: backdropPath, isWatched: watch != nil, isHidden: hidesSpoilers)
                    .frame(width: typeSize.isAccessibilitySize ? nil : stillWidth)
                    .matchedTransitionSource(id: episode.key, in: stills)
                heading
            }
            synopsis
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            eyebrow
            Text(episode.name)
                .font(.headline)
                .foregroundStyle(hasAired ? Color.primary : Palette.secondaryText)
            if let line = EpisodeFormat.airLine(airDate, hasAired: hasAired) {
                line
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityLabel(spokenAirLine(line))
            }
            if let watch {
                EpisodeFormat.watchedLine(watch)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "Episode 3", with an Up Next pill on the next one to watch.
    private var eyebrow: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            Text("Episode \(episode.episodeNumber)")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(Palette.secondaryText)
            if isNextUp {
                Text("Up Next")
                    .font(.caption2.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Palette.prominentFillLabel)
                    .padding(.horizontal, Metrics.spacingXSmall)
                    .padding(.vertical, ShowDetailViewConstants.badgeVerticalPadding)
                    .background(Palette.prominentFill, in: .capsule)
            }
        }
    }

    /// A few lines of the summary, blurred behind a reveal label while it could spoil, or a note that TMDB has none yet.
    @ViewBuilder private var synopsis: some View {
        if let overview = episode.overview, !overview.isEmpty {
            Text(overview)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .lineLimit(ShowDetailViewConstants.episodeOverviewLineLimit)
                .blur(radius: hidesSpoilers ? ShowDetailViewConstants.spoilerTextBlurRadius : 0)
                .accessibilityHidden(hidesSpoilers)
                .overlay { if hidesSpoilers { revealLabel } }
                .motionSensitiveAnimation(.smooth, value: hidesSpoilers)
        } else {
            Text("No synopsis yet.")
                .font(.subheadline)
                .italic()
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var revealLabel: some View {
        Label("Tap to Reveal", systemImage: ShowDetailViewConstants.Symbol.spoiler)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.primary)
            .padding(.horizontal, Metrics.spacingSmall)
            .padding(.vertical, Metrics.spacingTiny)
            .glassEffect(.regular, in: .capsule)
            .accessibilityLabel(Text("Synopsis hidden to avoid spoilers"))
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

    /// The air line with the length in words, since the badge on the still is hidden from VoiceOver.
    private func spokenAirLine(_ line: Text) -> Text {
        guard let runtime = episode.runtime else { return line }
        return Text("\(line), \(EpisodeFormat.length(minutes: runtime))")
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
                stills: stills
            ) {} onOpen: {}
        }
    }
    .listStyle(.plain)
    .task { await model.load() }
}
