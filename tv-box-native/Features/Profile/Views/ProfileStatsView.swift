import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The two counts that open pages, as cards with a few of the shows behind them: every rating, and the shows finished.
struct ProfileStatsView: View {
    let model: ProfileModel
    let owner: ProfileOwner

    /// Only the layout changes with the text size, never the views, so each card keeps its identity as text grows.
    var body: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall), accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
            NavigationLink(value: PeopleRoute.ratings(owner.member, nil)) {
                StatCard(
                    title: "Shows Rated", symbol: ProfileViewConstants.Symbol.shows, value: model.stats.showsRated, shows: rated,
                    note: owner.isYou && !model.unrated.isEmpty ? Text("\(model.unrated.count) to rate") : nil
                )
            }
            .accessibilityIdentifier(AccessibilityID.Profile.library("ratings"))
            NavigationLink(value: PeopleRoute.library(owner.member, .history, .finished)) {
                StatCard(title: "Finished", symbol: ProfileViewConstants.Symbol.finished, value: model.history.count, shows: finished)
            }
            .accessibilityIdentifier(AccessibilityID.Profile.library(ProfileSection.history.name))
        }
        .buttonStyle(.pressable)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Profile.stats)
    }

    /// The best-rated shows, first in front.
    private var rated: [ShowRef] {
        model.ratings.buckets.reversed().flatMap(\.shows).prefix(ProfileViewConstants.statPosters)
            .map { ShowRef(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath) }
    }

    /// The latest finished shows, newest in front.
    private var finished: [ShowRef] {
        model.history.prefix(ProfileViewConstants.statPosters)
            .map { ShowRef(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath) }
    }
}

/// A count under its name, with a few of its shows fanned out beside it.
private struct StatCard: View {
    let title: LocalizedStringKey
    let symbol: String
    let value: Int
    let shows: [ShowRef]
    /// What's waiting on the page behind the count.
    var note: Text?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: symbol)
                    .labelStyle(StatLabelStyle(showsIcon: !typeSize.isAccessibilitySize))
                    .textRole(.statLabel)
                Spacer(minLength: 0)
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Palette.secondaryText)
            }
            HStack(alignment: .center) {
                Text(value, format: .number)
                    .textRole(.statValue)
                    .contentTransition(.numericText(value: Double(value)))
                Spacer(minLength: 0)
                PosterFan(shows: shows)
            }
            if let note {
                note
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .contentTransition(.numericText())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Metrics.spacingMedium)
        .profileCard()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(note.map { Text("\(Text(title)), \(value), \($0)") } ?? Text("\(Text(title)), \(value)"))
        .accessibilityAddTraits(.isButton)
    }
}

/// A stat's symbol and title; at the largest text sizes the symbol gives its room to the words, while the title stays the same view.
private struct StatLabelStyle: LabelStyle {
    let showsIcon: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if showsIcon { configuration.icon }
            configuration.title
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ProfileStatsView(model: model, owner: PreviewSamples.owner)
            .padding()
            .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
