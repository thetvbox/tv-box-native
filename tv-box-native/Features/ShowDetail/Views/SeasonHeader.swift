import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The season picker, the member's and the group's ratings of that season, and marking the whole season watched or unwatched.
struct SeasonHeader: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void
    @State private var showingRatings = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HStack {
                picker
                Spacer()
                menu
            }
            if let number = model.selectedSeason {
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                    Text("Rate this season")
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    StarRatingControl(
                        label: Text("Season \(number) rating"),
                        rating: model.seasonRatings[number]?.rating,
                        font: .body
                    ) { rating in
                        Task { await model.rateSeason(number, rating: rating) }
                    }
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonRating)
                }
                if let group = model.seasonGroupRating(number) {
                    groupAverage(group, season: number)
                }
            }
        }
        .sheet(isPresented: $showingRatings) {
            if let number = model.selectedSeason {
                MemberRatingsSheet(title: "Season \(number) Ratings", ratings: model.memberRatings(season: number))
            }
        }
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
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Season \(season) group rating, \(average) stars from ^[\(group.count) rating](inflect: true)"))
        .accessibilityHint(Text("Shows who rated it."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonGroupRating)
    }

    private var picker: some View {
        Picker("Season", selection: selection) {
            ForEach(model.realSeasons) { season in
                Text(season.name).tag(Optional(season.seasonNumber))
            }
        }
        .pickerStyle(.menu)
        .font(.headline)
        .buttonStyle(.glass)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonPicker)
    }

    private var selection: Binding<Int?> {
        Binding {
            model.selectedSeason
        } set: { number in
            guard let number else { return }
            Task { await model.selectSeason(number) }
        }
    }

    private var menu: some View {
        Menu {
            Menu {
                WatchDateMenuItems(onPick: { date in Task { await model.markSeasonWatched(on: date) } }, onChooseDate: onChooseDate)
            } label: {
                Label("Mark Season Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
            }
            Button("Unmark Season", systemImage: ShowDetailViewConstants.Symbol.unmark, role: .destructive) {
                Task { await model.unmarkSeason() }
            }
        } label: {
            Label("Season Actions", systemImage: ShowDetailViewConstants.Symbol.more)
                .labelStyle(.iconOnly)
        }
        .buttonStyle(.glass)
        .disabled(model.selectedSeasonDetail == nil)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonMenu)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List { SeasonHeader(model: model) {} }
    .task { await model.load() }
}
