import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A profile below its header on one grouped page: counts that open pages, the ratings, recent diary days, shelves, and dropped shows.
struct ProfileBody<Header: View>: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @ViewBuilder let header: Header

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                VStack(spacing: Metrics.spacingLarge) {
                    VStack(spacing: Metrics.spacingMedium) {
                        header
                        if let message = model.loadError {
                            ErrorText(message: message, alignment: .center)
                        }
                    }
                    .padding(.top, Metrics.spacingSmall)
                    ProfileStatsView(model: model, owner: owner)
                    if case let ratings = model.ratings, !ratings.isEmpty {
                        RatingChart(distribution: ratings, owner: owner)
                            .padding(Metrics.spacingMedium)
                            .profileCard()
                    }
                }
                .padding(.horizontal, Metrics.spacingMedium)
                ProfileDiaryCard(model: model, owner: owner)
                ProfileWatchlistShelf(model: model, owner: owner)
                ProfileListsShelf(model: model, owner: owner)
                ProfileDroppedRow(model: model, owner: owner)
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
