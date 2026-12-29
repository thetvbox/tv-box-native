import Foundation
import Testing
import TVBoxData
@testable import TVBoxHome
import TVBoxTestSupport

/// What Airing Soon says of a day's episodes, and how it groups them by day.
struct AiringScheduleTests {
    private static let season = TmdbFixtures.seasonDetail(season: 3, episodes: (1...4).map {
        TmdbFixtures.episode(season: 3, number: $0, airDate: nil, isFinale: $0 == 4)
    })

    @Test(arguments: [
        (1...1, SeasonOccasion.premiere), (1...2, .premiere), (2...3, nil), (4...4, .finale), (3...4, .finale), (1...4, .wholeSeason)
    ] as [(ClosedRange<Int>, SeasonOccasion?)])
    func aSeasonsFirstAndLastDaysAreSaid(episodes: ClosedRange<Int>, occasion: SeasonOccasion?) {
        #expect(SeasonOccasion(first: episodes.lowerBound, last: episodes.upperBound, in: Self.season) == occasion)
    }

    @Test func theLastEpisodeListedSoFarIsntCalledAFinale() {
        let unfinished = TmdbFixtures.seasonDetail(season: 1, episodes: (1...3).map { TmdbFixtures.episode(number: $0, airDate: nil) })
        #expect(SeasonOccasion(first: 3, last: 3, in: unfinished) == nil)
    }

    @Test func aFilmLengthSeasonOfOneEpisodeIsAPremiere() {
        let single = TmdbFixtures.seasonDetail(season: 1, episodes: [TmdbFixtures.episode(number: 1, airDate: nil, isFinale: true)])
        #expect(SeasonOccasion(first: 1, last: 1, in: single) == .premiere)
    }

    @Test func showsOnTheSameDayShareIt() {
        let first = DataFixtures.date("2026-12-30T00:00:00Z"), second = DataFixtures.date("2027-01-03T00:00:00Z")
        let upcoming = [airing(1, on: first), airing(2, on: first), airing(3, on: second)]
        let sections = HomeSections(cards: [], continueWatching: [], upcoming: upcoming, airingCards: [], waiting: [])

        #expect(sections.airingDays.map(\.id) == [first, second])
        #expect(sections.airingDays.map { $0.episodes.map(\.showID) } == [[1, 2], [3]])
    }

    private func airing(_ showID: Int, on day: Date) -> UpcomingEpisode {
        UpcomingEpisode(
            showID: showID, showName: "Show", episode: TmdbFixtures.episode(number: 1, airDate: nil),
            lastNumber: 1, day: day, occasion: nil, episodesBefore: 0, provider: nil
        )
    }
}
