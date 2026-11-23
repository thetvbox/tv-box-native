import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The four headline numbers, two by two or one per row at the largest text sizes; shows open History, episodes and hours the Diary.
struct ProfileStatsView: View {
    let stats: ProfileStats
    let onOpen: (ProfileSection) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only the layout changes with the text size, never the views, so each tile keeps its identity as text grows.
    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
                rated
                finished
            }
            .fixedSize(horizontal: false, vertical: true)
            AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
                episodes
                hours
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var rated: some View {
        tile(stats.showsRated, "Shows Rated", symbol: ProfileViewConstants.Symbol.shows) { onOpen(.history) }
    }

    private var finished: some View {
        tile(stats.finished, "Finished", symbol: ProfileViewConstants.Symbol.finished) { onOpen(.history) }
    }

    private var episodes: some View {
        tile(stats.episodesWatched, "Episodes", symbol: ProfileViewConstants.Symbol.episodes) { onOpen(.diary) }
    }

    private var hours: some View {
        tile(stats.hoursWatched, "Hours", symbol: ProfileViewConstants.Symbol.hours) { onOpen(.diary) }
    }

    private func tile(_ value: Int, _ title: LocalizedStringKey, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { tileContent(value, title, symbol: symbol) }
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
    ProfileStatsView(stats: model.stats) { _ in }
        .padding()
        .task { await model.load() }
}
