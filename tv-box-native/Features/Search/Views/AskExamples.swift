import SwiftUI
import TVBoxDesignSystem

/// A few plain-words searches on Search's front page, so members find out Apple Intelligence can read one; a tap asks it.
struct AskExamples: View {
    let ask: (String) -> Void

    private static let examples: [LocalizedStringResource] = [
        "Short British mysteries",
        "Like Severance, but funny",
        "Finished dramas to binge",
        "Korean thrillers from the last few years"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Ask Apple Intelligence"))
                .padding(.horizontal, Metrics.spacingMedium)
            ScrollView(.horizontal) {
                HStack(spacing: Metrics.spacingXSmall) {
                    ForEach(Self.examples.indices, id: \.self) { index in
                        let words = String(localized: Self.examples[index])
                        Button {
                            ask(words)
                        } label: {
                            Label(words, systemImage: SearchViewConstants.Symbol.ask)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, Metrics.chipHorizontalPadding)
                                .frame(minHeight: Metrics.chipHeight)
                                .adaptiveGlass(in: .capsule)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityHint(Text("Asks Apple Intelligence for these shows."))
                        .accessibilityIdentifier(AccessibilityID.Search.askExample(index))
                    }
                }
                .padding(.horizontal, Metrics.spacingMedium)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }
}

#Preview {
    AskExamples { _ in }
}
