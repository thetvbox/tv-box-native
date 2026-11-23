import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// How far through the show the member is, one capsule per season, with Up Next and Mark All Watched until it's finished.
struct ShowProgressView: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void
    let onJumpToNextUp: () -> Void

    var body: some View {
        let tracking = model.tracking
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HStack(alignment: .firstTextBaseline) {
                Text(summary(tracking))
                    .textRole(.rowDetail)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.progress)
                Spacer()
                if tracking.isFinished {
                    Label("Finished", systemImage: ShowDetailViewConstants.Symbol.finished)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.success)
                }
            }
            if let progress = model.progress {
                SeasonCapsules(segments: progress.segments)
            }
            if !tracking.isFinished, (tracking.totalEpisodes ?? 0) > 0 {
                GlassEffectContainer {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Metrics.spacingSmall) { actions }
                        VStack(alignment: .leading, spacing: Metrics.spacingSmall) { actions }
                    }
                    .controlSize(.large)
                }
                .padding(.top, Metrics.spacingXSmall)
            }
        }
    }

    /// Up Next and Mark All Watched, each taking an equal share of the row, or the whole width once stacked.
    @ViewBuilder private var actions: some View {
        if let next = model.nextUp {
            Button(action: onJumpToNextUp) {
                Label("Up Next: S\(next.seasonNumber), E\(next.episodeNumber)", systemImage: ShowDetailViewConstants.Symbol.nextUp)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .foregroundStyle(Palette.prominentFillLabel)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.prominentFill)
            .accessibilityLabel(Text("Up Next, Season \(next.seasonNumber), Episode \(next.episodeNumber), \(next.name)"))
            .accessibilityHint(Text("Scrolls to the episode."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.nextUp)
        }
        Menu {
            WatchDateMenuItems(onPick: { date in Task { await model.markAllWatched(on: date) } }, onChooseDate: onChooseDate)
        } label: {
            Label("Mark All Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
                .fontWeight(.semibold)
                .lineLimit(1)
                .foregroundStyle(Palette.secondaryFillLabel)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(Palette.secondaryFill)
        .disabled(model.isMarkingAll)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.markAll)
    }

    private func summary(_ tracking: ShowTracking) -> LocalizedStringKey {
        guard let total = tracking.totalEpisodes, total > 0 else { return "No episodes yet" }
        return "\(min(tracking.watchedCount, total)) of \(total) episodes watched"
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List { ShowProgressView(model: model, onChooseDate: {}, onJumpToNextUp: {}) }
    .task { await model.load() }
}
