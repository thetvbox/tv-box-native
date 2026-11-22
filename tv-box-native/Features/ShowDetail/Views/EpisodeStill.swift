import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// An episode's wide still with its length on glass, dimmed once watched and blurred while it could spoil.
struct EpisodeStill: View {
    let episode: TmdbEpisode
    let backdropPath: String?
    var size: TmdbImage.Size = .w300
    var cornerRadius = ShowDetailViewConstants.stillCornerRadius
    var isWatched = false
    var isHidden = false

    var body: some View {
        Palette.quietFill
            .aspectRatio(ShowDetailViewConstants.stillAspectRatio, contentMode: .fit)
            .overlay {
                RemoteImage(url: TmdbImage.still(episode.stillPath, size: size)) { placeholder }
            }
            .overlay {
                Color.black
                    .opacity(isWatched ? 1 - ShowDetailViewConstants.watchedStillOpacity : 0)
            }
            .blur(radius: isHidden ? ShowDetailViewConstants.spoilerBlurRadius : 0, opaque: true)
            .overlay(alignment: .topLeading) { watchedMark }
            .overlay(alignment: .bottomTrailing) { length }
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
            .motionSensitiveAnimation(.snappy, value: isWatched)
            .motionSensitiveAnimation(.smooth, value: isHidden)
            .accessibilityHidden(true)
    }

    /// The show's backdrop, faded, under the episode's number in large rounded numerals.
    private var placeholder: some View {
        ZStack {
            RemoteImage(url: TmdbImage.backdrop(backdropPath, size: size))
                .opacity(ShowDetailViewConstants.placeholderBackdropOpacity)
            Text(episode.episodeNumber, format: .number)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(Palette.secondaryText)
                .minimumScaleFactor(ShowDetailViewConstants.actionMinimumScale)
        }
    }

    @ViewBuilder private var watchedMark: some View {
        if isWatched {
            Image(systemName: ShowDetailViewConstants.Symbol.watched)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(Metrics.spacingTiny)
                .transition(.scale.combined(with: .opacity))
        }
    }

    @ViewBuilder private var length: some View {
        if let runtime = episode.runtime {
            Text(EpisodeFormat.shortLength(minutes: runtime))
                .font(.caption2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, Metrics.spacingXSmall)
                .padding(.vertical, ShowDetailViewConstants.badgeVerticalPadding)
                .glassEffect(.regular, in: .capsule)
                .environment(\.colorScheme, .dark)
                .padding(Metrics.spacingTiny)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    VStack {
        if let episode = model.selectedSeasonDetail?.episodes.first {
            EpisodeStill(episode: episode, backdropPath: model.show?.backdropPath)
            EpisodeStill(episode: episode, backdropPath: nil, isWatched: true)
            EpisodeStill(episode: episode, backdropPath: nil, isHidden: true)
        }
    }
    .frame(width: ShowDetailViewConstants.stillWidth * 2)
    .task { await model.load() }
}
