import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A plain-words search: a card offering to ask Apple Intelligence, then what it understood as chips over the shows it found.
struct AskSearchSection<Grid: View>: View {
    let model: AskModel
    /// What's in the search field now.
    let words: String
    @ViewBuilder let grid: ([TmdbShowSummary]) -> Grid

    var body: some View {
        switch model.phase {
        case let .asking(asked) where asked == words:
            card {
                ProgressView()
                Text("Understanding your request…")
                    .foregroundStyle(Palette.secondaryText)
            }
        case let .answered(asked, understood, shows) where asked == words:
            answer(understood: understood, shows: shows)
        case let .notUnderstood(asked) where asked == words:
            Text("Apple Intelligence couldn't turn that into a search. Try naming a genre, a country, or a show it's like.")
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
                .accessibilityIdentifier(AccessibilityID.Search.askUnclear)
        default:
            Button {
                Task { await model.ask(words) }
            } label: {
                card {
                    Image(systemName: SearchViewConstants.Symbol.ask)
                        .font(.title3)
                        .symbolRenderingMode(.multicolor)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                        Text("Ask Apple Intelligence")
                            .font(.headline)
                        Text(verbatim: "“\(words)”")
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                    }
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.pressable)
            .accessibilityIdentifier(AccessibilityID.Search.ask)
        }
    }

    private func answer(understood: [String], shows: [TmdbShowSummary]) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("What You Asked For"))
            ScrollView(.horizontal) {
                HStack(spacing: Metrics.spacingXSmall) {
                    ForEach(understood, id: \.self) { chip in
                        Text(verbatim: chip)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, Metrics.chipHorizontalPadding)
                            .frame(minHeight: Metrics.chipHeight)
                            .adaptiveGlass(in: .capsule)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .accessibilityElement(children: .combine)
            if shows.isEmpty {
                Text("No shows match all of that. Try asking for less.")
                    .foregroundStyle(Palette.secondaryText)
            } else {
                grid(shows)
            }
        }
        .accessibilityIdentifier(AccessibilityID.Search.askAnswer)
    }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: Metrics.spacingSmall) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Metrics.spacingMedium)
            .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
    }
}

#Preview {
    let data = PreviewSamples.environment(.ready).data
    if let interpreter = SearchIntelligence.standIn.interpreter {
        AskSearchSection(model: AskModel(services: data.search, interpreter: interpreter), words: "finished dramas") { _ in EmptyView() }
            .padding()
    }
}
