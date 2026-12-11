import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A member's ratings on their own page: every one grouped by stars, best first, or only those of the bar that was tapped.
struct RatingsPage: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let rating: Double?

    var body: some View {
        List {
            if buckets.isEmpty {
                ContentUnavailableView(
                    "No Ratings Yet",
                    systemImage: ProfileViewConstants.Symbol.ratingsEmpty,
                    description: owner.isYou
                        ? Text("Rate a show from its page, and it'll show up here.")
                        : Text("@\(owner.member.username) hasn't rated a show yet.")
                )
            }
            ForEach(buckets) { bucket in
                Section {
                    ForEach(bucket.shows) { show in row(show) }
                } header: {
                    if rating == nil {
                        SectionTitle(Text("\(Image(systemName: ProfileViewConstants.Symbol.star)) \(bucket.rating, format: .number)"))
                            .accessibilityLabel(Text("\(bucket.rating, format: .number) stars"))
                    }
                }
            }
        }
        .navigationTitle(title)
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(AccessibilityID.Profile.ratingsPage)
        .refreshable { await model.refresh() }
    }

    private var title: Text {
        rating.map { Text("Rated \($0, format: .number)") } ?? Text("Ratings")
    }

    /// The ratings in use, highest first, narrowed to one value when a bar was tapped.
    private var buckets: [RatingBucket] {
        model.ratings.buckets
            .filter { !$0.shows.isEmpty && (rating == nil || $0.rating == rating) }
            .reversed()
    }

    private func row(_ show: ShowRating) -> some View {
        NavigationLink(value: owner.route(for: ShowRoute(id: show.showID, name: show.showName, posterPath: show.showPosterPath))) {
            ShowRow(
                name: show.showName,
                posterPath: show.showPosterPath,
                detail: Text("Rated \(show.ratedAt, format: .dateTime.month(.abbreviated).day().year())"),
                rating: show.rating,
                provider: model.providers[show.showID]
            )
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        RatingsPage(model: model, owner: PreviewSamples.owner, rating: nil)
    }
    .task { await model.load() }
}
