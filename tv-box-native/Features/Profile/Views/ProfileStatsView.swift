import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The four headline numbers, two by two or one per row at the largest text sizes; Finished opens History and Episodes the Diary.
struct ProfileStatsView: View {
    let stats: ProfileStats
    let onOpen: (ProfileSection) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only the layout changes with the text size, never the views, so each tile keeps its identity as text grows.
    var body: some View {
        let pair = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Metrics.spacingSmall))
            : AnyLayout(HStackLayout(spacing: Metrics.spacingSmall))
        VStack(spacing: Metrics.spacingSmall) {
            pair {
                rated
                finished
            }
            .fixedSize(horizontal: false, vertical: true)
            pair {
                episodes
                hours
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var rated: some View {
        tile(stats.showsRated, "Shows Rated", symbol: ProfileViewConstants.Symbol.shows)
    }

    private var finished: some View {
        tile(stats.finished, "Finished", symbol: ProfileViewConstants.Symbol.finished) { onOpen(.history) }
    }

    private var episodes: some View {
        tile(stats.episodesWatched, "Episodes", symbol: ProfileViewConstants.Symbol.episodes) { onOpen(.diary) }
    }

    private var hours: some View {
        tile(stats.hoursWatched, "Hours", symbol: ProfileViewConstants.Symbol.hours)
    }

    @ViewBuilder
    private func tile(_ value: Int, _ title: LocalizedStringKey, symbol: String, action: (() -> Void)? = nil) -> some View {
        if let action {
            Button(action: action) { tileContent(value, title, symbol: symbol) }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(Text(title)), \(value)"))
                .accessibilityAddTraits(.isButton)
        } else {
            tileContent(value, title, symbol: symbol)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(Text(title)), \(value)"))
        }
    }

    private func tileContent(_ value: Int, _ title: LocalizedStringKey, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Label(title, systemImage: symbol)
                .labelStyle(StatLabelStyle(showsIcon: !typeSize.isAccessibilitySize))
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            Text(value, format: .number)
                .font(.title.weight(.bold))
                .contentTransition(.numericText(value: Double(value)))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Metrics.spacingSmall)
        .background(.fill.tertiary, in: .rect(cornerRadius: Metrics.controlCornerRadius, style: .continuous))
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
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.profile(for: AppUser.sample().id)
    ProfileStatsView(stats: model.stats) { _ in }
        .padding()
        .task { await model.load() }
}
