import SwiftUI
import TVBoxDesignSystem
import TVBoxHome

/// Every show with an episode waiting, side by side like the TV app's Continue Watching, the next card peeking in from the edge.
struct ContinueWatchingCarousel: View {
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(
                "Continue Watching",
                seeAll: cards.count >= HomeViewConstants.continueWatchingSeeAllCount ? .continueWatching : nil,
                seeAllIdentifier: AccessibilityID.Home.continueWatchingSeeAll
            )
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(cards) { card in
                        UpNextCardView(card: card, zoom: zoom, actions: actions)
                            .containerRelativeFrame(.horizontal) { length, _ in width(in: length) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            .accessibilityIdentifier(AccessibilityID.Home.nowWatching)
            .motionSensitiveAnimation(.snappy, value: cards.map(\.id))
        }
    }

    /// One card across on a phone, leaving room for the next to peek in; two across on an iPad.
    private func width(in length: CGFloat) -> CGFloat {
        let columns = sizeClass == .regular ? HomeViewConstants.continueWatchingWideColumns : 1
        let spaced = (length - Metrics.spacingSmall * CGFloat(columns - 1)) / CGFloat(columns)
        return cards.count > columns ? spaced * HomeViewConstants.continueWatchingPeek : spaced
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            ContinueWatchingCarousel(cards: model.continueWatching, zoom: zoom, actions: actions)
        }
    }
    .task { await model.load() }
}
