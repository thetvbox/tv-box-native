import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The four headline numbers, two by two or one per row at the largest text sizes; each pushes the page behind its count.
struct ProfileStatsView: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only the layout changes with the text size, never the views, so each tile keeps its identity as text grows.
    var body: some View {
        let stats = model.stats
        return VStack(spacing: Metrics.spacingSmall) {
            AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
                tile(stats.showsRated, "Shows Rated", symbol: ProfileViewConstants.Symbol.shows, opens: .history, order: .rating)
                tile(stats.finished, "Finished", symbol: ProfileViewConstants.Symbol.finished, opens: .history, order: .finished)
            }
            .fixedSize(horizontal: false, vertical: true)
            AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
                tile(stats.episodesWatched, "Episodes", symbol: ProfileViewConstants.Symbol.episodes, opens: .diary)
                tile(stats.hoursWatched, "Hours", symbol: ProfileViewConstants.Symbol.hours, opens: .diary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Profile.stats)
    }

    /// A stat that pushes its section, History opening in the order that matches what was counted.
    private func tile(
        _ value: Int, _ title: LocalizedStringKey, symbol: String, opens section: ProfileSection, order: HistoryOrder = .recent
    ) -> some View {
        NavigationLink(value: PeopleRoute.library(owner.member, section, order)) {
            tileContent(value, title, symbol: symbol)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(Text(title)), \(value)"))
        .accessibilityAddTraits(.isButton)
    }

    private func tileContent(_ value: Int, _ title: LocalizedStringKey, symbol: String) -> some View {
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
        .background(Palette.card, in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
        .contentShape(.rect)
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
    }
    .task { await model.load() }
}
