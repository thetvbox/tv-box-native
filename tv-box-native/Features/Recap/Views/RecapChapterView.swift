import SwiftUI
import TVBoxRecap

/// What one chapter of the year says.
struct RecapChapterView: View {
    let chapter: RecapChapter
    let recap: YearRecap
    let card: Image?
    let played: Bool
    let startOver: () -> Void

    var body: some View {
        switch chapter {
        case .opening: RecapOpeningPage(year: recap.year, played: played)
        case .watching: RecapWatchingPage(recap: recap, played: played)
        case .months: RecapMonthsPage(recap: recap, played: played)
        case .finished: RecapFinishedPage(shows: recap.finished, played: played)
        case .favorites: RecapFavoritesPage(shows: recap.topShows, played: played)
        case .ratings: RecapRatingsPage(recap: recap, played: played)
        case .rewatches: RecapRewatchesPage(recap: recap, played: played)
        case .sharing: RecapSharingPage(year: recap.year, card: card, played: played, startOver: startOver)
        }
    }
}

#Preview {
    RecapChapterView(chapter: .months, recap: PreviewSamples.yearRecap, card: nil, played: true) {}
        .padding()
}
