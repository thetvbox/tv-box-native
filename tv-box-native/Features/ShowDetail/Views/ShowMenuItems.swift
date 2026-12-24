import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Everything done to a show now and then, in the bar's one menu, so the page itself keeps to watching it.
struct ShowMenuItems: View {
    let model: ShowDetailModel
    let onLists: () -> Void
    let onChangeService: () -> Void
    let onChooseFinishDate: () -> Void
    let onRewatch: () -> Void

    var body: some View {
        let tracking = model.tracking
        Button("Add to List…", systemImage: ShowDetailViewConstants.Symbol.lists, action: onLists)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.lists)
        if model.isUnderWay {
            Button(
                model.isOnWatchlist ? "Remove from Watchlist" : "Add to Watchlist",
                systemImage: model.isOnWatchlist ? ShowDetailViewConstants.Symbol.watchlistOn : ShowDetailViewConstants.Symbol.watchlist
            ) { Task { await model.toggleWatchlist() } }
        }
        if tracking.canTrackNowWatching, !tracking.isDropped {
            Button(
                nowWatchingTitle,
                systemImage: tracking.isNowWatching ? ShowDetailViewConstants.Symbol.hide : ShowDetailViewConstants.Symbol.nowWatching
            ) { Task { await model.toggleNowWatching() } }
        }
        Button("Change Service…", systemImage: ShowDetailViewConstants.Symbol.streaming, action: onChangeService)
        if (tracking.totalEpisodes ?? 0) > 0, !tracking.isFinished {
            Menu {
                WatchDateMenuItems(
                    onPick: { date in Task { await model.markAllWatched(on: date) } }, onChooseDate: onChooseFinishDate
                )
            } label: {
                Label("Mark All Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
            }
            .disabled(model.isMarkingAll)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.markAll)
        }
        // A finished show's card logs one; this is for a show seen before that has more to watch since.
        if !model.rewatches.isEmpty, !tracking.isFinished {
            Button("Log Rewatch…", systemImage: ShowDetailViewConstants.Symbol.rewatch, action: onRewatch)
        }
        if tracking.canDrop {
            Button(
                tracking.isDropped ? "Pick Back Up" : "Drop Show",
                systemImage: tracking.isDropped ? ShowDetailViewConstants.Symbol.pickUp : ShowDetailViewConstants.Symbol.drop,
                role: tracking.isDropped ? nil : .destructive
            ) { Task { await model.toggleDropped() } }
        }
    }

    private var nowWatchingTitle: LocalizedStringKey {
        if model.tracking.isNowWatching { return "Remove from Continue Watching" }
        return model.isUnderWay ? "Put Back in Continue Watching" : "Start Watching"
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    Menu("More") { ShowMenuItems(model: model, onLists: {}, onChangeService: {}, onChooseFinishDate: {}, onRewatch: {}) }
        .task { await model.load() }
}
