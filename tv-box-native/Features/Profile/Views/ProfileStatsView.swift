import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The two counts that open pages, as cards with a chevron: every rating, and the shows finished, which counts what its page lists.
struct ProfileStatsView: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only the layout changes with the text size, never the views, so each card keeps its identity as text grows.
    var body: some View {
        AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
            tile(
                model.stats.showsRated, "Shows Rated", symbol: ProfileViewConstants.Symbol.shows,
                opens: .ratings(owner.member, nil), id: AccessibilityID.Profile.library("ratings")
            )
            tile(
                model.history.count, "Finished", symbol: ProfileViewConstants.Symbol.finished,
                opens: .library(owner.member, .history, .finished), id: AccessibilityID.Profile.library(ProfileSection.history.name)
            )
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Profile.stats)
    }

    private func tile(_ value: Int, _ title: LocalizedStringKey, symbol: String, opens route: PeopleRoute, id: String) -> some View {
        NavigationLink(value: route) {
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
                Text(value, format: .number)
                    .textRole(.statValue)
                    .contentTransition(.numericText(value: Double(value)))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(Metrics.spacingSmall)
            .profileCard()
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(Text(title)), \(value)"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(id)
    }
}

/// How much was watched, as plain words under the name like a bio line: facts to read, not buttons, so no card and no chevron.
struct WatchTotals: View {
    let episodes: Int
    let hours: Int

    /// One line of words, not a control to aim at; hours appear once there's at least one, never as "0 hours".
    var body: some View {
        line
            .font(.subheadline)
            .multilineTextAlignment(.center)
            .accessibilityLabel(spoken)
            .accessibilityIdentifier(AccessibilityID.Profile.watchTotals)
    }

    private var line: Text {
        let episodesTotal = total(episodes, symbol: ProfileViewConstants.Symbol.episodes, one: "episode", many: "episodes")
        return hours > 0 ? Text("\(episodesTotal)\u{2003}\(hoursTotal)") : episodesTotal
    }

    private var spoken: Text {
        hours > 0
            ? Text("^[\(episodes) episode](inflect: true) and ^[\(hours) hour](inflect: true) watched")
            : Text("^[\(episodes) episode](inflect: true) watched")
    }

    private var hoursTotal: Text {
        total(hours, symbol: ProfileViewConstants.Symbol.hours, one: "hour", many: "hours")
    }

    private func total(_ value: Int, symbol name: String, one: LocalizedStringKey, many: LocalizedStringKey) -> Text {
        Text("\(symbol(name)) \(number(value)) \(word(value, one: one, many: many))")
    }

    private func symbol(_ name: String) -> Text {
        Text(Image(systemName: name)).foregroundStyle(Palette.secondaryText)
    }

    private func number(_ value: Int) -> Text {
        Text(value, format: .number).fontWeight(.semibold).monospacedDigit()
    }

    private func word(_ value: Int, one: LocalizedStringKey, many: LocalizedStringKey) -> Text {
        Text(value == 1 ? one : many).foregroundStyle(Palette.secondaryText)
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
        VStack {
            WatchTotals(episodes: 21, hours: 9)
            ProfileStatsView(model: model, owner: PreviewSamples.owner)
        }
        .padding()
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
