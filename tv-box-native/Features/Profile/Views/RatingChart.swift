import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How the member's ratings spread across half stars, as bars like Watch Time's; tap one to pick it, then see its shows.
struct RatingChart: View {
    let distribution: RatingDistribution
    let owner: ProfileOwner
    @State private var selected: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            header
            // The line under the bars keeps a button's height, so the card doesn't grow when one appears there.
            VStack(alignment: .leading, spacing: 0) {
                ProfileBars(bars: bars, picked: selected.map(AccessibilityID.Profile.ratingBar), hint: Text("Picks this rating.")) { id in
                    let rating = steps.first { AccessibilityID.Profile.ratingBar($0) == id }
                    selected = rating == selected ? nil : rating
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text("Ratings"))
                .accessibilityIdentifier(AccessibilityID.Profile.ratings)
                selection
            }
        }
        .motionSensitiveAnimation(.snappy, value: selected)
    }

    /// The picked rating and how many shows have it, with the way to them; a hint until a bar is picked.
    @ViewBuilder private var selection: some View {
        if let selected, let bucket = filled.first(where: { $0.rating == selected }) {
            HStack(spacing: Metrics.spacingSmall) {
                Label {
                    Text("\(bucket.rating, format: .number) stars · ^[\(bucket.shows.count) show](inflect: true)")
                } icon: {
                    Image(systemName: ShowDetailViewConstants.Symbol.starFull)
                        .foregroundStyle(Palette.accent)
                }
                .font(.subheadline.weight(.semibold))
                .contentTransition(.numericText())
                Spacer(minLength: Metrics.spacingXSmall)
                NavigationLink(value: PeopleRoute.ratings(owner.member, bucket.rating)) {
                    Text("See Shows")
                }
                .buttonStyle(ChipButtonStyle(isSelected: true))
                .accessibilityLabel(Text("See shows rated \(bucket.rating, format: .number) stars"))
                .accessibilityIdentifier(AccessibilityID.Profile.ratingShows)
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        } else {
            Text("Tap a bar to see the shows rated that.")
                .textRole(.meta)
                .frame(minHeight: Metrics.minimumTapTarget, alignment: .leading)
        }
    }

    /// The title and the average side by side, stacked once larger text would squeeze them.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                average
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                average
            }
        }
    }

    private var title: some View {
        Text("Ratings")
            .textRole(.sectionTitle)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var average: some View {
        if let average = distribution.average {
            Text("\(average, format: .number.precision(.fractionLength(1))) average")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
                .contentTransition(.numericText())
        }
    }

    /// A bar for every half star, named under the whole ones.
    private var bars: [ProfileBar] {
        distribution.buckets.map { bucket in
            let isWhole = bucket.rating.truncatingRemainder(dividingBy: 1) == 0
            return ProfileBar(
                id: AccessibilityID.Profile.ratingBar(bucket.rating),
                label: isWhole ? bucket.rating.formatted(.number) : "",
                value: bucket.shows.count,
                spokenName: Text("\(bucket.rating, format: .number) stars"),
                spokenValue: Text("^[\(bucket.shows.count) show](inflect: true)")
            )
        }
    }

    /// Every half star from the lowest rating to five.
    private var steps: [Double] {
        Array(stride(from: DataLimits.ratingStep, through: DataLimits.maximumRating, by: DataLimits.ratingStep))
    }

    /// The ratings that hold at least one show.
    private var filled: [RatingBucket] { distribution.filled }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        RatingChart(distribution: model.ratings, owner: PreviewSamples.owner)
            .padding()
    }
    .task { await model.load() }
}
