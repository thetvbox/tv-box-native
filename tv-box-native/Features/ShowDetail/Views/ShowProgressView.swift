import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// How far through the show the member is, one capsule per season, with Mark All Watched until it's finished.
struct ShowProgressView: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void
    let onJumpToNextUp: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let tracking = model.tracking
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle("Progress")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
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
            Text(summary(tracking))
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.progress)
            if !tracking.isFinished, (tracking.totalEpisodes ?? 0) > 0 {
                GlassEffectContainer {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Metrics.spacingSmall) { actions(stretched: typeSize.isAccessibilitySize) }
                        VStack(alignment: .leading, spacing: Metrics.spacingSmall) { actions(stretched: true) }
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: tracking.isFinished) { _, finished in finished }
    }

    /// Up Next and Mark All Watched; stacked or at the largest sizes, each stretches across so its title has the whole width to wrap in.
    @ViewBuilder private func actions(stretched: Bool) -> some View {
        if let next = model.nextUp {
            Button(action: onJumpToNextUp) {
                Label("Up Next: S\(next.seasonNumber), E\(next.episodeNumber)", systemImage: ShowDetailViewConstants.Symbol.nextUp)
                    .labelStyle(StackedActionLabelStyle(stretched: stretched))
            }
            .buttonStyle(.glassProminent)
            .accessibilityLabel(Text("Up Next, Season \(next.seasonNumber), Episode \(next.episodeNumber), \(next.name)"))
            .accessibilityHint(Text("Scrolls to the episode."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.nextUp)
        }
        Menu {
            WatchDateMenuItems(onPick: { date in Task { await model.markAllWatched(on: date) } }, onChooseDate: onChooseDate)
        } label: {
            Label("Mark All Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
                .labelStyle(StackedActionLabelStyle(stretched: stretched))
        }
        .buttonStyle(.glass)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.markAll)
    }

    private func summary(_ tracking: ShowTracking) -> LocalizedStringKey {
        guard let total = tracking.totalEpisodes, total > 0 else { return "No episodes yet" }
        return "\(min(tracking.watchedCount, total)) of \(total) episodes watched"
    }
}

/// The symbol beside the title, or the title alone across the whole width once the actions stretch.
private struct StackedActionLabelStyle: LabelStyle {
    let stretched: Bool

    func makeBody(configuration: Configuration) -> some View {
        if stretched {
            configuration.title
                .frame(maxWidth: .infinity)
        } else {
            Label(configuration)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List { ShowProgressView(model: model, onChooseDate: {}, onJumpToNextUp: {}) }
    .task { await model.load() }
}
