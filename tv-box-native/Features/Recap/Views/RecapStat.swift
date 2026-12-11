import SwiftUI
import TVBoxDesignSystem

/// A page's headline figure: what it counts, the figure itself, and a line about it, read by VoiceOver as one sentence.
struct RecapStat<Figure: View>: View {
    let title: LocalizedStringKey
    var caption: Text?
    let played: Bool
    @ViewBuilder let figure: Figure

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            RecapHeading(title)
                .recapReveal(played)
            figure
            if let caption {
                caption
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(RecapViewConstants.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .recapReveal(played, order: RecapViewConstants.Beat.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    RecapStat(title: "Episodes Watched", caption: Text(verbatim: "Across 3 shows."), played: true) {
        CountUpNumber(value: 25, played: true)
    }
}
