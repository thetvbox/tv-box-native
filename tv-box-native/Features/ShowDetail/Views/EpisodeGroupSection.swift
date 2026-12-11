import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Who else in the group has watched the episode, each with their monogram and the day, newest first.
struct EpisodeGroupSection: View {
    let group: EpisodeGroupModel

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionTitle("Watched by the Group")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.episodeGroup)
    }

    @ViewBuilder private var content: some View {
        switch group.phase {
        case .loaded where group.watches.isEmpty:
            Text("No one else has watched it yet.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        case .loaded:
            ForEach(group.watches) { watch in
                row(watch)
            }
        case .failed:
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                ErrorText(message: group.errorMessage ?? "", alignment: .leading)
                Button("Try Again") { Task { await group.load() } }
                    .secondaryActionStyle()
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.retryEpisodeGroup)
            }
        case .idle, .loading:
            ProgressView()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ watch: GroupWatch) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            Monogram(name: PersonName(username: watch.username), size: ShowDetailViewConstants.groupMonogramSize, textStyle: .subheadline)
            VStack(alignment: .leading) {
                Text(verbatim: "@\(watch.username)")
                    .font(.body.weight(.semibold))
                when(watch)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func when(_ watch: GroupWatch) -> Text {
        guard let day = watch.watchedAt else { return Text("Watched, date unknown") }
        return Text("Watched \(day.formatted(date: .abbreviated, time: .omitted))")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail(OfflineConstants.Watching.shogun)
    VStack {
        if let episode = model.selectedSeasonDetail?.episodes.first {
            EpisodeGroupSection(group: model.groupWatches(of: episode))
        }
    }
    .padding()
    .task { await model.load() }
}
