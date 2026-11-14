import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxHome

/// The shows in progress as a paging row of wide cards, the next one peeking in from the edge.
struct NowWatchingCarousel: View {
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let neighborScale = reduceMotion ? 1 : HomeViewConstants.neighborScale
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Now Watching")
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: HomeViewConstants.cardSpacing) {
                    ForEach(cards) { card in
                        UpNextCardView(card: card, zoom: zoom, actions: actions)
                            .carouselPage()
                            .scrollTransition(axis: .horizontal) { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : neighborScale)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            .motionSensitiveAnimation(.snappy, value: cards.map(\.id))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.nowWatching)
        }
    }
}

/// Two blank cards in the carousel's layout while Home loads.
struct NowWatchingPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Now Watching")
            ScrollView(.horizontal) {
                HStack(spacing: HomeViewConstants.cardSpacing) {
                    ForEach(0..<HomeViewConstants.placeholderCardCount, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous)
                            .fill(Palette.secondaryFill)
                            .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
                            .carouselPage()
                    }
                }
            }
            .scrollDisabled(true)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading your shows")
    }
}

private extension View {
    /// A card as wide as the screen less a peek of the next one, up to a comfortable reading width.
    func carouselPage() -> some View {
        containerRelativeFrame(.horizontal) { length, _ in
            min(length - HomeViewConstants.cardPeek, HomeViewConstants.cardMaximumWidth)
        }
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            if model.cards.isEmpty {
                NowWatchingPlaceholder()
            } else {
                NowWatchingCarousel(cards: model.cards, zoom: zoom, actions: actions)
            }
        }
    }
    .task { await model.load() }
}
