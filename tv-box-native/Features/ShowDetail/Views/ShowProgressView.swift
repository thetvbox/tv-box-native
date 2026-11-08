import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// How far through the show the member is, one capsule per season, with Mark All Watched until it's finished.
struct ShowProgressView: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void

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
                Menu {
                    WatchDateMenuItems(onPick: { date in Task { await model.markAllWatched(on: date) } }, onChooseDate: onChooseDate)
                } label: {
                    Label("Mark All Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.markAll)
            }
        }
        .sensoryFeedback(.success, trigger: tracking.isFinished) { _, finished in finished }
    }

    private func summary(_ tracking: ShowTracking) -> LocalizedStringKey {
        guard let total = tracking.totalEpisodes, total > 0 else { return "No episodes yet" }
        return "\(min(tracking.watchedCount, total)) of \(total) episodes watched"
    }
}
