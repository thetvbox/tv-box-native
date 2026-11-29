import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// How far through the show you are, a card per season, then the episode to watch next as a card of its own.
struct ShowProgressView: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void
    let onChooseEpisodeDate: (TmdbEpisode) -> Void
    let onJumpToNextUp: () -> Void
    let onSelectSeason: (Int) -> Void

    var body: some View {
        let tracking = model.tracking
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        summaryText(tracking)
                        Spacer(minLength: Metrics.spacingXSmall)
                        trailing(tracking)
                    }
                    VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                        summaryText(tracking)
                        trailing(tracking)
                    }
                }
                if let progress = model.progress, progress.segments.count > 1 {
                    SeasonProgressGrid(progress: progress, onSelect: onSelectSeason)
                } else if let segment = model.progress?.segments.first {
                    ProgressCapsule(fraction: segment.fraction, fill: Palette.accent, track: Palette.quietFill)
                        .frame(height: Metrics.progressCapsuleHeight)
                        .motionSensitiveAnimation(.snappy, value: segment)
                }
            }
            if let next = model.nextUp {
                NextEpisodeCard(model: model, episode: next, onJump: onJumpToNextUp) {
                    onChooseEpisodeDate(next)
                }
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .motionSensitiveAnimation(.snappy, value: model.nextUp?.key)
    }

    private func summaryText(_ tracking: ShowTracking) -> some View {
        Text(summary(tracking))
            .textRole(.rowDetail)
            .contentTransition(.numericText())
            .accessibilityIdentifier(AccessibilityID.ShowDetail.progress)
    }

    /// Finished once every episode is watched; until then a small menu marks the rest, out of the way of the next episode.
    @ViewBuilder private func trailing(_ tracking: ShowTracking) -> some View {
        if tracking.isFinished {
            Label("Finished", systemImage: ShowDetailViewConstants.Symbol.finished)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.success)
        } else if (tracking.totalEpisodes ?? 0) > 0 {
            Menu {
                Section("Mark Every Episode Watched") {
                    WatchDateMenuItems(onPick: { date in Task { await model.markAllWatched(on: date) } }, onChooseDate: onChooseDate)
                }
            } label: {
                Label("Mark All", systemImage: ShowDetailViewConstants.Symbol.markAll)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .buttonStyle(.chip)
            .disabled(model.isMarkingAll)
            .accessibilityLabel(Text("Mark All Watched"))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.markAll)
        }
    }

    private func summary(_ tracking: ShowTracking) -> LocalizedStringKey {
        guard let total = tracking.totalEpisodes, total > 0 else { return "No episodes yet" }
        let watched = min(tracking.watchedCount, total)
        guard watched < total, watched > 0 else { return "\(watched) of \(total) episodes watched" }
        return "\(watched) of \(total) watched · \(total - watched) to go"
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List { ShowProgressView(model: model, onChooseDate: {}, onChooseEpisodeDate: { _ in }, onJumpToNextUp: {}, onSelectSeason: { _ in }) }
        .task { await model.load() }
}
