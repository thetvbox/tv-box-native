import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A profile on one grouped page: header, watch time, counts, and ratings, then diary days, shelves, and dropped shows, side by side when wide.
struct ProfileBody<Header: View>: View {
    let model: ProfileModel
    let owner: ProfileOwner
    /// Opens Year in Review on a year, from Watch Time; nil on someone else's profile.
    var openYearInReview: ((Int) -> Void)?
    @ViewBuilder let header: Header

    var body: some View {
        ScrollView {
            WideColumns(spacing: Metrics.spacingExtraLarge) {
                VStack(spacing: Metrics.spacingLarge) {
                    VStack(spacing: Metrics.spacingMedium) {
                        header
                        if let message = model.loadError {
                            ErrorText(message: message, alignment: .center)
                        }
                    }
                    .padding(.top, Metrics.spacingSmall)
                    // A new member has nothing to total yet, and zeros would read as a scold.
                    if model.stats.episodesWatched > 0 {
                        WatchTimeCard(breakdown: model.watchTime(), openYearInReview: openYearInReview)
                    }
                    ProfileStatsView(model: model, owner: owner)
                    if case let ratings = model.ratings, !ratings.isEmpty {
                        RatingChart(distribution: ratings, owner: owner)
                            .padding(Metrics.spacingMedium)
                            .profileCard()
                    }
                }
                .padding(.horizontal, Metrics.spacingMedium)
            } trailing: {
                // A plain stack at its full height: a lazy one kept re-measuring the page's end on iOS 26 and never settled.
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
        .refreshable { await model.refresh() }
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
