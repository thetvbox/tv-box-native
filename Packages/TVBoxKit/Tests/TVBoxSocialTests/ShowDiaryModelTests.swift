import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct ShowDiaryModelTests {
    private let ada = DataFixtures.otherUserID
    private let watched = FakeWatchedBackend()
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let rewatches = FakeRewatchBackend()

    private func makeModel() -> ShowDiaryModel {
        let library = LibraryBackends(
            watched: watched, ratings: ratings, watchlist: FakeShowRowBackend(), started: FakeShowRowBackend(),
            dismissed: FakeShowRowBackend(), dropped: FakeShowRowBackend(), rewatches: rewatches,
            lists: FakeListsBackend(), follows: FakeFollowsBackend()
        )
        return ShowDiaryModel(memberID: ada, showID: 7, backends: ShowDiaryBackends(library: library))
    }

    @Test func theDiaryListsTheMembersEpisodesNewestFirstWithTheUndatedLast() async {
        watched.episodes = [
            DataFixtures.episode(user: ada, show: 7, episode: 1, at: "2026-05-01T10:00:00Z"),
            DataFixtures.episode(user: ada, show: 7, episode: 3, at: "1970-01-01T00:00:00Z", unknown: true),
            DataFixtures.episode(user: ada, show: 7, episode: 2, at: "2026-05-02T10:00:00Z"),
            DataFixtures.episode(user: ada, show: 7, episode: 4, at: "1970-01-01T00:00:00Z", unknown: true),
            DataFixtures.episode(user: ada, show: 7, episode: 5, at: "2026-05-02T10:00:00Z"),
            DataFixtures.episode(user: DataFixtures.userID, show: 7, episode: 6),
            DataFixtures.episode(user: ada, show: 8, episode: 7)
        ]
        ratings.rows = [DataFixtures.showRating(user: ada, show: 7, rating: 4.5)]
        rewatches.rewatches = [
            DataFixtures.rewatch(user: ada, show: 7, at: "2026-01-01T00:00:00Z"),
            DataFixtures.rewatch(user: ada, show: 7, at: "2026-03-01T00:00:00Z")
        ]
        let model = makeModel()

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.episodes.map(\.episodeNumber) == [5, 2, 1, 4, 3])
        #expect(model.rating?.rating == 4.5)
        let newestRewatch = DataFixtures.date("2026-03-01T00:00:00Z")
        #expect(model.rewatches.map(\.rewatchedAt) == [newestRewatch, DataFixtures.date("2026-01-01T00:00:00Z")])
        #expect(!model.isEmpty)
    }

    @Test func aMemberWhoNeverWatchedTheShowHasAnEmptyDiary() async {
        let model = makeModel()
        await model.load()

        #expect(model.isEmpty)
    }

    @Test func aFailedReadCanBeTriedAgain() async {
        rewatches.failure = TestError()
        let model = makeModel()
        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        rewatches.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
        #expect(model.loadError == nil)
    }
}
