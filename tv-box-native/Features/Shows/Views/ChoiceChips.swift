import SwiftUI
import TVBoxDesignSystem

/// Something to choose by name, such as a genre, with its symbol and how many shows it would leave where they're known.
struct Choice: Identifiable, Equatable {
    let id: String
    let title: String
    var symbol: String?
    var matches: Int?
}

/// Choices as chips that fill in while they're on, wrapping onto as many lines as they need; rows with checks at the largest text sizes.
struct ChoiceChips: View {
    let choices: [Choice]
    let chosen: Set<String>
    let toggle: (Choice) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ForEach(choices) { choice in
                button(choice) { row(choice) }
                    .buttonStyle(.plain)
            }
        } else {
            FlowLayout(spacing: Metrics.spacingXSmall, lineSpacing: 0) {
                ForEach(choices) { choice in
                    button(choice) { chip(choice) }
                        .buttonStyle(.chip(isSelected: chosen.contains(choice.id)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .motionSensitiveAnimation(.snappy, value: chosen)
        }
    }

    /// One that would leave nothing can't be turned on, but one already on can always be turned off.
    private func button(_ choice: Choice, @ViewBuilder label: () -> some View) -> some View {
        let isOn = chosen.contains(choice.id)
        return Button { toggle(choice) } label: { label() }
            .disabled(choice.matches == 0 && !isOn)
            .accessibilityLabel(choice.matches.map { Text("\(choice.title), ^[\($0) show](inflect: true)") } ?? Text(choice.title))
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityID.Choice.chip(choice.title))
    }

    private func chip(_ choice: Choice) -> some View {
        HStack(spacing: Metrics.spacingBullet) {
            if let symbol = choice.symbol {
                Image(systemName: symbol)
                    .imageScale(.small)
            }
            Text(choice.title)
            if let matches = choice.matches {
                Text(matches, format: .number)
                    .fontWeight(.regular)
                    .foregroundStyle(chosen.contains(choice.id) ? Palette.prominentFillLabel : Palette.secondaryText)
            }
        }
        .opacity(choice.matches == 0 && !chosen.contains(choice.id) ? ShowsViewConstants.unchosenOpacity : 1)
    }

    private func row(_ choice: Choice) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            Text(choice.title)
                .frame(maxWidth: .infinity, alignment: .leading)
            if chosen.contains(choice.id) {
                Image(systemName: ShowsViewConstants.Symbol.chosen)
                    .foregroundStyle(Palette.accent)
            }
        }
        .contentShape(.rect)
    }
}

#Preview {
    @Previewable @State var chosen: Set = ["Drama"]
    Form {
        ChoiceChips(
            choices: ["Comedy", "Crime", "Drama", "Mystery"].map { Choice(id: $0, title: $0, symbol: "theatermasks", matches: $0.count) },
            chosen: chosen
        ) { chosen.formSymmetricDifference([$0.id]) }
    }
}
