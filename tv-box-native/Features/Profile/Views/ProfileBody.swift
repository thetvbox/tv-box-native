import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A profile on one page: header, watch time, counts, and ratings, then diary days, shelves, and dropped shows, side by side when wide.
struct ProfileBody<Header: View>: View {
    let model: ProfileModel
    let owner: ProfileOwner
    /// How Watch Time opens Year in Review; nil on someone else's profile.
    var review: YearInReviewLink?
    @ViewBuilder let header: Header

    var body: some View {
        ScrollView {
            WideColumns(spacing: Metrics.spacingExtraLarge) {
                VStack(spacing: Metrics.spacingSmall) {
                    VStack(spacing: Metrics.spacingMedium) {
                        header
                        if let message = model.loadError {
                            ErrorText(message: message, alignment: .center)
                        }
                    }
                    .padding(.top, Metrics.spacingSmall)
                    // A new member has nothing to total yet, and zeros would read as a scold.
                    if model.stats.episodesWatched > 0 {
                        WatchTimeCard(
                            breakdown: model.watchTime(), owner: owner, picks: model.activityPicks, day: model.today, review: review
                        )
                    }
                    ProfileStatsView(model: model, owner: owner)
                    if case let ratings = model.ratings, !ratings.isEmpty {
                        RatingChart(distribution: ratings, owner: owner)
                            .padding(Metrics.spacingMedium)
                            .cardBackground()
                    }
                }
                .pageMargins()
            } trailing: {
                // Every card at once, at its full height.
                VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                    ProfileDiaryCard(model: model, owner: owner)
                    ProfileWatchlistShelf(model: model, owner: owner)
                    ProfileListsShelf(model: model, owner: owner)
                    ProfileDroppedRow(model: model, owner: owner)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, Metrics.spacingLarge)
        }
        .background(Palette.groupedBackground)
        .pullToRefresh { await model.refresh() }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        ProfileBody(model: model, owner: owner) {
            Text(verbatim: "@\(owner.member.username)")
        }
    }
    .task { await model.load() }
}
