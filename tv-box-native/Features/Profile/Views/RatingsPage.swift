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
            if owner.isYou, rating == nil { UnratedSection(model: model) }
            if buckets.isEmpty, !owner.isYou || model.unrated.isEmpty {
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

    /// When it was rated, or that the stars are the average of its seasons' until the show has its own.
    private func detail(of show: ShowRating) -> Text {
        if let seasons = model.rated.seasonCounts[show.showID] {
            return Text("From ^[\(seasons) season rating](inflect: true)")
        }
        return Text("Rated \(show.ratedAt, format: .dateTime.month(.abbreviated).day().year())")
    }

    private func row(_ show: ShowRating) -> some View {
        NavigationLink(value: owner.route(for: ShowRoute(id: show.showID, name: show.showName, posterPath: show.showPosterPath))) {
            ShowRow(
                name: show.showName,
                posterPath: show.showPosterPath,
                detail: detail(of: show),
                rating: show.rating,
                provider: model.providers[show.showID]
            )
        }
    }
}

/// The shows the member has finished but not rated, each with its stars to tap, a few at a time.
private struct UnratedSection: View {
    let model: ProfileModel
    @State private var showsAll = false

    var body: some View {
        let unrated = model.unrated
        if !unrated.isEmpty {
            Section {
                ForEach(showsAll ? unrated : Array(unrated.prefix(ProfileViewConstants.unratedPreviewCount)), id: \.showID) { show in
                    UnratedRow(show: show) { rating in Task { await model.rate(show, rating: rating) } }
                }
                if !showsAll, unrated.count > ProfileViewConstants.unratedPreviewCount {
                    Button("Show All \(unrated.count)") { showsAll = true }
                }
            } header: {
                SectionTitle("How Were These?")
                    .accessibilityIdentifier(AccessibilityID.Profile.toRate)
            } footer: {
                Text("Shows you've finished and haven't rated.")
                    .foregroundStyle(Palette.secondaryText)
            }
            .motionSensitiveAnimation(.snappy, value: unrated.map(\.showID))
        }
    }
}

/// A finished show over five stars; rating it moves it down among the rest.
private struct UnratedRow: View {
    let show: ShowActivity
    let onRate: (Double) -> Void

    var body: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
            PosterImage(path: show.showPosterPath, size: .w154, compact: true)
                .frame(width: ProfileViewConstants.rowPosterWidth)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: show.showName)
                    .font(.body.weight(.semibold))
                StarRatingControl(label: Text("Rate \(show.showName)"), rating: nil) { rating in
                    if let rating { onRate(rating) }
                }
                // Five stars at the very largest sizes would be wider than the row.
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
