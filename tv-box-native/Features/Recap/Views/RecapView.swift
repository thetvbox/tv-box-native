import SwiftUI
import TVBoxRecap

/// Year in Review, full screen: a page per chapter of the member's year, the year picked from the title, and the year's card to share.
struct RecapView: View {
    let model: RecapModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @State private var chapter: RecapChapter? = .opening
    @State private var card: Image?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .modifier(YearMenu(model: model))
                .toolbar { toolbar }
                .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        }
        .fontDesign(.rounded)
        .onChange(of: model.recap?.year, initial: true) {
            chapter = .opening
            card = renderCard()
        }
        .onChange(of: colorScheme) { card = renderCard() }
        .sensoryFeedback(.selection, trigger: model.recap?.year)
    }

    @ViewBuilder private var content: some View {
        if let recap = model.recap {
            RecapPager(recap: recap, card: card, chapter: $chapter)
                .id(recap.year)
        } else {
            ContentUnavailableView(
                "Nothing to Look Back On Yet",
                systemImage: RecapViewConstants.Symbol.empty,
                description: Text("Watch, rate, or rewatch a show, and your year appears here.")
            )
        }
    }

    private var title: Text {
        model.recap.map { Text($0.year, format: .number.grouping(.never)) } ?? Text("Year in Review")
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) { dismiss() }
                .accessibilityIdentifier(AccessibilityID.Recap.close)
        }
        if let card, let year = model.recap?.year {
            ToolbarItem(placement: .primaryAction) {
                RecapShareLink(card: card, year: year) {
                    Label("Share", systemImage: RecapViewConstants.Symbol.share)
                }
                .accessibilityIdentifier(AccessibilityID.Recap.share)
            }
        }
    }

    /// Draws the year's share card at the screen's scale, in the current appearance.
    private func renderCard() -> Image? {
        guard let recap = model.recap else { return nil }
        let renderer = ImageRenderer(content: RecapShareCard(recap: recap).environment(\.colorScheme, colorScheme))
        renderer.scale = displayScale
        return renderer.uiImage.map(Image.init(uiImage:))
    }
}

/// Puts the member's years in a menu under the title, when there is more than one to pick from.
private struct YearMenu: ViewModifier {
    let model: RecapModel

    func body(content: Content) -> some View {
        if model.years.count > 1 {
            content.toolbarTitleMenu {
                Picker("Year", selection: Binding(get: { model.recap?.year ?? 0 }, set: { model.select($0) })) {
                    ForEach(model.years, id: \.self) { year in
                        Text(year, format: .number.grouping(.never))
                    }
                }
            }
        } else {
            content
        }
    }
}

#Preview {
    RecapView(model: PreviewSamples.recap)
}
