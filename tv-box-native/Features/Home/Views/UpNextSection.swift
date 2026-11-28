import SwiftUI
import TVBoxDesignSystem
import TVBoxHome

/// A titled run of shows in progress as rows, divided like a grouped list.
struct UpNextSection: View {
    let title: LocalizedStringKey
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            HomeSectionHeader(title)
            VStack(spacing: 0) {
                ForEach(cards) { card in
                    UpNextRow(card: card, zoom: zoom, actions: actions)
                    if card.id != cards.last?.id {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
        }
    }
}

/// Home's shape in grey while it loads: a wide card, then a few rows.
struct HomePlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            RoundedRectangle(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous)
                .fill(Palette.quietFill)
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                Text(verbatim: "Up Next")
                    .textRole(.sectionTitle)
                ForEach(0..<HomeViewConstants.placeholderRowCount, id: \.self) { _ in
                    HStack(spacing: Metrics.spacingSmall) {
                        RoundedRectangle(cornerRadius: Metrics.posterCornerRadius, style: .continuous)
                            .fill(Palette.quietFill)
                            .frame(width: HomeViewConstants.rowThumbnailWidth)
                            .aspectRatio(HomeViewConstants.stillAspectRatio, contentMode: .fit)
                        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                            Text(verbatim: "A show in progress").textRole(.rowTitle)
                            Text(verbatim: "S1, E1 · An episode").textRole(.rowDetail)
                        }
                    }
                }
            }
            .redacted(reason: .placeholder)
        }
        .padding(.horizontal, Metrics.spacingMedium)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading your shows")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            if model.cards.isEmpty {
                HomePlaceholder()
            } else {
                UpNextSection(title: "Up Next", cards: model.cards, zoom: zoom, actions: actions)
            }
        }
    }
    .task { await model.load() }
}
