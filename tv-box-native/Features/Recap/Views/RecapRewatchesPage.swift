import SwiftUI
import TVBoxDesignSystem
import TVBoxRecap

/// How many times the member went back to a show this year, and the shows they went back to most.
struct RecapRewatchesPage: View {
    let recap: YearRecap
    let played: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            RecapStat(title: "Rewatches", caption: caption, played: played) {
                CountUpNumber(value: recap.rewatchCount, played: played)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                ForEach(Array(recap.rewatches.prefix(RecapViewConstants.rewatchLimit).enumerated()), id: \.element.id) { index, show in
                    RecapShowRow(show: show) {
                        Text("^[\(show.count) time](inflect: true)")
                    }
                    .recapSlide(played, order: index + RecapViewConstants.Beat.detail)
                }
            }
            .padding(.top, Metrics.spacingMedium)
        }
    }

    private var caption: Text {
        Text("You went back to ^[\(recap.rewatches.count) show](inflect: true).")
    }
}

#Preview {
    RecapRewatchesPage(recap: PreviewSamples.yearRecap, played: true)
        .padding()
}
