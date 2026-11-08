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
                segments(progress.segments)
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

    private func segments(_ segments: [SeasonSegment]) -> some View {
        HStack(spacing: Metrics.progressCapsuleSpacing) {
            ForEach(segments, id: \.seasonNumber) { segment in
                Capsule()
                    .fill(Palette.secondaryFill)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(Palette.accent)
                            .scaleEffect(x: fraction(segment), y: 1, anchor: .leading)
                    }
                    .frame(height: Metrics.progressCapsuleHeight)
                    .clipShape(.capsule)
            }
        }
        .motionSensitiveAnimation(.snappy, value: segments)
        .accessibilityHidden(true)
    }

    private func fraction(_ segment: SeasonSegment) -> CGFloat {
        segment.total > 0 ? CGFloat(segment.watched) / CGFloat(segment.total) : 0
    }

    private func summary(_ tracking: ShowTracking) -> LocalizedStringKey {
        guard let total = tracking.totalEpisodes, total > 0 else { return "No episodes yet" }
        return "\(min(tracking.watchedCount, total)) of \(total) episodes watched"
    }
}
