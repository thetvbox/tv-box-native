import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Over the episodes: how much of the show is watched, a pill per season, then rating the one on screen and marking all of it.
struct EpisodesHeader: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void
    @State private var showingRatings = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            SectionHeader(Text("Episodes")) { standing }
                .pageMargins()
            if let progress = model.progress {
                SeasonPills(segments: progress.segments, selected: model.selectedSeason) { number in
                    Task { await model.selectSeason(number) }
                }
            }
            if let number = model.selectedSeason {
                VStack(alignment: .leading, spacing: 0) {
                    AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                        StarRatingControl(
                            label: Text("Season \(number) rating"), rating: model.seasonRatings[number]?.rating, font: .body
                        ) { rating in
                            Task { await model.rateSeason(number, rating: rating) }
                        }
                        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonRating)
                        Spacer(minLength: 0)
                        MarkSeasonButton(model: model, onChooseDate: onChooseDate)
                    }
                    if let group = model.seasonGroupRating(number) {
                        groupAverage(group, season: number)
                    }
                }
                .pageMargins()
            }
        }
        .sheet(isPresented: $showingRatings) {
            if let number = model.selectedSeason {
                MemberRatingsSheet(title: "Season \(number) Ratings", ratings: model.memberRatings(season: number))
            }
        }
    }

    /// "51 of 60 watched", or once it's all watched, Finished or Caught Up by whether the show has ended.
    @ViewBuilder private var standing: some View {
        let tracking = model.tracking
        Group {
            if tracking.isFinished {
                let hasEnded = model.show?.hasEnded == true
                Label(
                    hasEnded ? "Finished" : "Caught Up",
                    systemImage: hasEnded ? ShowDetailViewConstants.Symbol.finished : ShowDetailViewConstants.Symbol.seasonDone
                )
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.success)
            } else if let total = tracking.totalEpisodes, total > 0 {
                Text("\(min(tracking.watchedCount, total)) of \(total) watched")
                    .foregroundStyle(Palette.secondaryText)
                    .contentTransition(.numericText())
            }
        }
        .font(.subheadline)
        .motionSensitiveAnimation(.snappy, value: tracking.watchedCount)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.progress)
    }

    /// The group's average for the season, opening who rated it.
    private func groupAverage(_ group: GroupRating, season: Int) -> some View {
        let average = group.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
        return Button { showingRatings = true } label: {
            HStack(spacing: Metrics.spacingTiny) {
                Image(systemName: ShowDetailViewConstants.Symbol.group)
                Text("Group average \(average)★ from ^[\(group.count) rating](inflect: true)")
                Image(systemName: ShowDetailViewConstants.Symbol.disclosure)
                    .imageScale(.small)
                    .fontWeight(.semibold)
            }
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
            .frame(minHeight: Metrics.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Season \(season) group rating, \(average) stars from ^[\(group.count) rating](inflect: true)"))
        .accessibilityHint(Text("Shows who rated it."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonGroupRating)
    }
}

/// Marks the season on screen watched with a tap, with other days and unmarking a hold away; once it's done, a menu to undo that.
private struct MarkSeasonButton: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void

    var body: some View {
        Group {
            if model.canMarkSeason {
                Menu {
                    WatchDateMenuItems(onPick: { date in Task { await model.markSeasonWatched(on: date) } }, onChooseDate: onChooseDate)
                    if (model.selectedSegment?.watched ?? 0) > 0 { unmark }
                } label: {
                    Label("Mark Season", systemImage: ShowDetailViewConstants.Symbol.markNext)
                } primaryAction: {
                    Task { await model.markSeasonWatched(on: .now) }
                }
            } else if (model.selectedSegment?.watched ?? 0) > 0 {
                Menu {
                    unmark
                } label: {
                    Label("Watched", systemImage: ShowDetailViewConstants.Symbol.seasonDone)
                }
            }
        }
        .buttonStyle(.chip)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonMenu)
    }

    private var unmark: some View {
        Button("Unmark Season", systemImage: ShowDetailViewConstants.Symbol.unmark, role: .destructive) {
            Task { await model.unmarkSeason() }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List { EpisodesHeader(model: model) {} }
        .task { await model.load() }
}
