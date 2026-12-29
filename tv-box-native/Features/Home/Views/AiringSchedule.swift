import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// Airing Soon as a schedule: each day with something on, how far off it is, and what comes out then.
struct AiringSchedule: View {
    let days: [AiringDay]
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let shows = Dictionary(cards.map { ($0.id, $0) }) { first, _ in first }
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Airing Soon")
            TileGrid(
                minimumWidth: HomeViewConstants.airingDayMinimumWidth,
                spacing: Metrics.spacingMedium,
                columns: typeSize.isAccessibilitySize ? 1 : nil
            ) {
                ForEach(days) { day in
                    VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                        AiringDayHeading(day: day.day)
                        VStack(spacing: Metrics.spacingSmall) {
                            ForEach(day.episodes) { airing in
                                if airing.id != day.episodes.first?.id { divider }
                                if let card = shows[airing.showID] {
                                    AiringRow(airing: airing, card: card, zoom: zoom, actions: actions)
                                }
                            }
                        }
                        .padding(Metrics.spacingSmall)
                        // Home's page is plain, where a card's own white would vanish in light.
                        .background(Palette.quietFill, in: .rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .pageMargins()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.airingSoon)
        }
    }

    private var divider: some View {
        Divider().padding(.leading, HomeViewConstants.airingPosterWidth + Metrics.spacingSmall)
    }
}

/// "Wednesday, December 30" with "In 2 Days" across from it, or under it at the largest text sizes.
private struct AiringDayHeading: View {
    let day: Date

    var body: some View {
        let when = AirDay(day: day)
        AdaptiveStack(regular: HStackLayout(alignment: .firstTextBaseline), accessible: VStackLayout(alignment: .leading, spacing: 0)) {
            when.heading
                .textRole(.rowTitle)
                .frame(maxWidth: .infinity, alignment: .leading)
            when.countdown
                .textRole(.rowDetail)
                .layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// One show's episode that day: what it is to its season, where it streams, what to watch before it, and a way to note the day.
private struct AiringRow: View {
    let airing: UpcomingEpisode
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    /// The service's logo and the mark under it, one above the other at any text size.
    @ScaledMetric(relativeTo: .footnote) private var logoSize = HomeViewConstants.airingLogoSize
    @WideScaledMetric(relativeTo: .body) private var posterWidth = HomeViewConstants.airingPosterWidth
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var addingToCalendar = false

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: zoomID))) {
                HStack(spacing: Metrics.spacingSmall) {
                    if !typeSize.isAccessibilitySize {
                        PosterImage(path: card.posterPath, size: .w185, compact: true)
                            .frame(width: posterWidth)
                    }
                    details
                }
                .contentShape(.rect)
                .matchedTransitionSource(id: zoomID, in: zoom)
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(card.isUpNext ? AccessibilityID.Home.airing(card.id) : AccessibilityID.Home.card(card.id))
            .contextMenu {
                calendarButton
                UpNextMenu(card: card, actions: actions)
            }
            calendarButton
                .labelStyle(.iconOnly)
                .font(.title3)
                .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
                .accessibilityLabel("Add \(card.name) to Calendar")
                .accessibilityIdentifier(AccessibilityID.Home.addToCalendar(card.id))
        }
        .sheet(isPresented: $addingToCalendar) {
            CalendarEventEditor(airing: airing)
                .ignoresSafeArea()
        }
    }

    private var calendarButton: some View {
        Button("Add to Calendar", systemImage: HomeViewConstants.Symbol.addToCalendar) { addingToCalendar = true }
    }

    /// Where the new episode comes out, or where the show streams until that's known.
    private var provider: ResolvedProvider? {
        airing.provider ?? card.provider
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(card.name)
                .textRole(.rowTitle)
            AiringWords.title(airing)
                .font(TextRole.rowDetail.font)
            if let provider {
                fact(Text(ServiceName.short(provider.name))) { ProviderBadge(provider: provider, size: logoSize) }
            }
            fact(AiringWords.before(airing)) {
                Image(systemName: airing.episodesBefore == 0 ? HomeViewConstants.Symbol.done : HomeViewConstants.Symbol.toWatchFirst)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func fact(_ words: Text, @ViewBuilder icon: () -> some View) -> some View {
        let drop = logoSize * HomeViewConstants.airingIconDrop
        return HStack(alignment: .firstTextBaseline, spacing: HomeViewConstants.captionSpacing) {
            icon()
                .frame(width: logoSize)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + drop }
            words
        }
        .textRole(.meta)
    }

    /// Kept apart from the show's tile when it's in Continue Watching as well.
    private var zoomID: String {
        card.isUpNext ? HomeViewConstants.airingZoom(card.id) : HomeViewConstants.cardZoom(card.id)
    }

    private var spoken: Text {
        let episode = Text("\(card.name), \(AiringWords.title(airing)), airs \(AirDay(day: airing.day).text)")
        let status = Text("\(episode), \(AiringWords.before(airing))")
        return provider.map { Text("\(status), on \(ServiceName.short($0.name))") } ?? status
    }
}

/// How Airing Soon puts an episode in words.
enum AiringWords {
    /// "Season 2 Finale · Episode 10", "Season 3 · Episodes 1–8", never the episode's own name, which could give something away.
    static func title(_ airing: UpcomingEpisode) -> Text {
        let number = airing.episode.seasonNumber
        let season = switch airing.occasion {
        case .premiere where number == 1: Text("Series Premiere")
        case .premiere: Text("Season \(number) Premiere")
        case .finale: Text("Season \(number) Finale")
        case .wholeSeason: Text("All of Season \(number)")
        case nil: Text("Season \(number)")
        }
        let first = airing.episode.episodeNumber
        let episodes = first == airing.lastNumber ? Text("Episode \(first)") : Text("Episodes \(first)–\(airing.lastNumber)")
        return Text("\(season) · \(episodes)")
    }

    /// What's left before it: "12 episodes to watch first", or that there's nothing.
    static func before(_ airing: UpcomingEpisode) -> Text {
        airing.episodesBefore == 0 ? Text("You're caught up") : Text("^[\(airing.episodesBefore) episode](inflect: true) to watch first")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            AiringSchedule(days: model.sections.airingDays, cards: model.sections.airingCards, zoom: zoom, actions: actions)
        }
    }
    .task { await model.load() }
}
