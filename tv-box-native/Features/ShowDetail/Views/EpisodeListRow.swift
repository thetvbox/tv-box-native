import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One episode's row in the season list, with swipe and menu actions; a hidden spoiler reveals on the first tap, and the next opens it.
struct EpisodeListRow: View {
    let model: ShowDetailModel
    let episode: TmdbEpisode
    let watch: EpisodeWatched?
    let isNextUp: Bool
    let mightSpoil: Bool
    let stills: Namespace.ID
    let onChooseDate: (TmdbEpisode) -> Void
    let onOpen: (TmdbEpisode) -> Void
    @Environment(\.hidesSpoilers) private var hidesSpoilers
    @State private var revealed = false

    var body: some View {
        row(hidden: hidesSpoilers && mightSpoil && !revealed)
    }

    private func row(hidden: Bool) -> some View {
        let hasAired = model.hasAired(episode)
        let isWatched = watch != nil
        return EpisodeRow(
            episode: episode,
            backdropPath: model.show?.backdropPath,
            watch: watch,
            hasAired: hasAired,
            airDate: model.airDate(of: episode),
            isNextUp: isNextUp,
            hidesSpoilers: hidden,
            stills: stills
        ) {
            Task { await model.toggleWatched(episode) }
        } onOpen: {
            if hidden {
                revealed = true
            } else {
                onOpen(episode)
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if hasAired {
                Button(
                    isWatched ? "Unwatch" : "Watched",
                    systemImage: isWatched ? ShowDetailViewConstants.Symbol.unmark : ShowDetailViewConstants.Symbol.watched
                ) {
                    Task { await model.toggleWatched(episode) }
                }
                .tint(isWatched ? Palette.mutedActionFill : Palette.prominentFill)
            }
        }
        .swipeActions(edge: .trailing) {
            if hasAired, model.canMarkWatchedUpTo(episode) {
                Button("Up to Here", systemImage: ShowDetailViewConstants.Symbol.upToHere) {
                    Task { await model.markWatchedUpTo(episode) }
                }
                .tint(Palette.indigoActionFill)
            }
        }
        .contextMenu {
            if hasAired { menu(episode, isWatched: isWatched) }
        }
    }

    @ViewBuilder
    private func menu(_ episode: TmdbEpisode, isWatched: Bool) -> some View {
        if isWatched {
            Button("Mark Unwatched", systemImage: ShowDetailViewConstants.Symbol.unmark) {
                Task { await model.toggleWatched(episode) }
            }
        } else {
            Button("Mark Watched", systemImage: ShowDetailViewConstants.Symbol.watched) {
                Task { await model.markWatched(episode, on: .now) }
            }
        }
        Button("Watched On…", systemImage: ShowDetailViewConstants.Symbol.calendar) { onChooseDate(episode) }
        Button("Watched, Date Unknown", systemImage: ShowDetailViewConstants.Symbol.unknownDate) {
            Task { await model.markWatched(episode, on: .unknown) }
        }
        if model.canMarkWatchedUpTo(episode) {
            Button("Mark Watched Up to Here", systemImage: ShowDetailViewConstants.Symbol.upToHere) {
                Task { await model.markWatchedUpTo(episode) }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    @Previewable @Namespace var stills
    List {
        if let episode = model.selectedSeasonDetail?.episodes.first {
            EpisodeListRow(
                model: model, episode: episode, watch: nil, isNextUp: true, mightSpoil: false, stills: stills
            ) { _ in } onOpen: { _ in }
        }
    }
    .listStyle(.plain)
    .task { await model.load() }
}
