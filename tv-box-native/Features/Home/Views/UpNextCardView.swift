import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The show watched most recently, as a wide artwork card: its next episode, a capsule per season, and a check to mark it.
struct UpNextCardView: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) {
            artwork
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: Metrics.spacingXSmall) {
                if let provider = card.provider {
                    UpNextPlayButton(card: card, provider: provider, size: HomeViewConstants.markButtonSize, actions: actions)
                }
                if let episode = card.readyEpisode {
                    UpNextMarkButton(card: card, episode: episode, size: HomeViewConstants.markButtonSize, actions: actions)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(Metrics.spacingMedium)
        }
        .contextMenu {
            UpNextMenu(card: card, actions: actions)
        } preview: {
            UpNextPreview(card: card)
        }
        .motionSensitiveAnimation(.snappy, value: card.status)
    }

    private var artwork: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            details
                .padding(Metrics.spacingMedium)
                .padding(.trailing, controlsWidth)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { CardBackdrop(card: card) }
        .overlay(alignment: .topLeading) { badges }
        .clipShape(.rect(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous))
        .matchedTransitionSource(id: HomeViewConstants.cardZoom(card.id), in: zoom)
    }

    /// Room for the round buttons over the card's corner, so the name and episode never run under them.
    private var controlsWidth: CGFloat {
        let buttons = [card.provider != nil, card.readyEpisode != nil].count { $0 }
        return CGFloat(buttons) * (HomeViewConstants.markButtonSize + Metrics.spacingXSmall)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            // At accessibility sizes the card's height goes to the name and episode instead.
            if !typeSize.isAccessibilitySize {
                Text("Continue Watching")
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
            }
            Text(card.name)
                .font(.title2.weight(.bold))
                .lineLimit(HomeViewConstants.nameLineLimit)
            UpNextStatusLine(card: card)
                .font(.subheadline.weight(.medium))
                .contentTransition(.numericText())
            if let segments = card.progress?.segments, !segments.isEmpty {
                SeasonCapsules(segments: segments, onArtwork: true)
                    .padding(.top, Metrics.spacingXSmall)
            }
        }
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(UpNextStatusLine.spoken(card))
    }

    @ViewBuilder private var badges: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if card.hasNewEpisode {
                Badge(Text("New Episode"))
            }
            Spacer(minLength: 0)
            if let provider = card.provider {
                ProviderBadge(provider: provider, size: HomeViewConstants.logoSize)
            }
        }
        .padding(Metrics.spacingSmall)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        if let card = model.cards.first {
            UpNextCardView(card: card, zoom: zoom, actions: actions)
                .padding()
        }
    }
    .task { await model.load() }
}
