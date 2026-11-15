import SwiftUI
import TVBoxRecap

/// How many episodes the year held, across how many shows and roughly how many hours.
struct RecapWatchingPage: View {
    let recap: YearRecap
    let played: Bool

    var body: some View {
        RecapStat(title: "Episodes Watched", caption: summary, played: played) {
            CountUpNumber(value: recap.episodesWatched, played: played)
        }
    }

    private var summary: Text {
        let shows = recap.showsWatched
        let hours = recap.hoursWatched
        return hours > 0
            ? Text("Across ^[\(shows) show](inflect: true), about ^[\(hours) hour](inflect: true) of TV.")
            : Text("Across ^[\(shows) show](inflect: true).")
    }
}

#Preview {
    RecapWatchingPage(recap: PreviewSamples.yearRecap, played: true)
        .padding()
}
