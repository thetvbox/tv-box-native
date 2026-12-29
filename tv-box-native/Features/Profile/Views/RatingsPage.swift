import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A member's ratings on their own page: every one grouped by stars, best first, or only those of the bar that was tapped.
struct RatingsPage: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let rating: Double?
    /// The shows being rated in the sheet over the page.
    @State private var round: RatingRound?

    var body: some View {
        List {
            if owner.isYou, rating == nil {
                UnratedSection(model: model, owner: owner) { round = model.ratingRound(from: $0) }
            }
            if buckets.isEmpty, !owner.isYou || model.unrated.isEmpty {
                EmptyState(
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
                            .accessibilityLabel(.stars(bucket.rating))
                    }
                }
            }
        }
        .navigationTitle(title)
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(AccessibilityID.Profile.ratingsPage)
        .pullToRefresh { await model.refresh() }
        .sheet(item: $round) { RatingSheet(round: $0) }
    }

    private var title: Text {
        rating.map { Text("Rated \($0, format: .number)") } ?? Text("Ratings")
    }

    /// The ratings in use, highest first, narrowed to one value when a bar was tapped.
    private var buckets: [RatingBucket] {
        model.ratings.filled.filter { rating == nil || $0.rating == rating }.reversed()
    }

    /// When it was rated, or that the stars are the average of its seasons' until the show has its own.
    private func detail(of show: ShowRating) -> Text {
        if let seasons = model.rated.seasonCounts[show.showID] {
            return Text("From ^[\(seasons) season rating](inflect: true)")
        }
        return Text("Rated \(show.ratedAt, format: .dateTime.month(.abbreviated).day().year())")
    }

    private func row(_ show: ShowRating) -> some View {
        NavigationLink(value: owner.route(for: ShowRoute(show.show))) {
            ShowRow(
                name: show.showName,
                posterPath: show.showPosterPath,
                detail: detail(of: show),
                rating: show.rating,
                provider: model.providers[show.showID]
            )
        }
        .swipeActions(edge: .leading) {
            if owner.isYou { changeButton(show).tint(Palette.prominentFill) }
        }
        .contextMenu {
            if owner.isYou { changeButton(show) }
        }
    }

    /// Opens the show's stars to change them, or to give it its own where they come from its seasons.
    private func changeButton(_ show: ShowRating) -> some View {
        let isFromSeasons = model.rated.seasonCounts[show.showID] != nil
        return Button(isFromSeasons ? "Rate Show" : "Change Rating", systemImage: ProfileViewConstants.Symbol.star) {
            round = model.ratingRound(changing: show)
        }
    }
}

/// The shows the member has finished but not rated, a few at a time, each with a button that opens its stars.
private struct UnratedSection: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let onRate: (ShowActivity) -> Void
    @State private var showsAll = false

    var body: some View {
        let unrated = model.unrated
        if !unrated.isEmpty {
            Section {
                ForEach(showsAll ? unrated : Array(unrated.prefix(ProfileViewConstants.unratedPreviewCount)), id: \.showID) { show in
                    UnratedRow(show: show, route: owner.route(for: ShowRoute(show.show))) { onRate(show) }
                }
                if !showsAll, unrated.count > ProfileViewConstants.unratedPreviewCount {
                    Button("Show All \(unrated.count)") { showsAll = true }
                }
            } header: {
                SectionTitle("How Were These?")
            } footer: {
                Text("Shows you've finished and haven't rated.")
                    .foregroundStyle(Palette.secondaryText)
            }
            .motionSensitiveAnimation(.snappy, value: unrated.map(\.showID))
        }
    }
}

/// A finished show, which opens its page, beside the button that opens its stars.
private struct UnratedRow: View {
    let show: ShowActivity
    let route: PeopleRoute
    let onRate: () -> Void

    var body: some View {
        // The link and Rate sit side by side, each pressed on its own, as Follow is beside a person.
        AdaptiveStack {
            NavigationLink(value: route) {
                ShowRow(name: show.showName, posterPath: show.showPosterPath, detail: detail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .hidesNavigationLinkIndicator()
            Button(action: onRate) {
                Text("Rate")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.prominentFillLabel)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Palette.prominentFill)
            .layoutPriority(1)
            .accessibilityLabel(Text("Rate \(show.showName)"))
            .accessibilityIdentifier(AccessibilityID.Profile.rate(show.showID))
        }
    }

    private var detail: Text {
        guard let finished = show.finishedAt, !show.finishedAtUnknown else { return Text("Finished a while ago") }
        return Text("Finished \(finished, format: .dateTime.month(.abbreviated).day().year())")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        RatingsPage(model: model, owner: PreviewSamples.owner, rating: nil)
    }
    .task { await model.load() }
}
