import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SeasonRatingStoreTests {
    private let backend = FakeSeasonRatingBackend(ratings: [
        DataFixtures.seasonRating(show: 1, season: 1, rating: 4),
        DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: 1, season: 2, rating: 1)
    ])

    private func loadedStore() async -> SeasonRatingStore {
        let store = SeasonRatingStore(backend: backend, userID: DataFixtures.userID)
        await store.load()
        return store
    }

    @Test func onlyTheMembersOwnSeasonsLoad() async {
        let store = await loadedStore()

        #expect(store.phase == .loaded)
        #expect(store.seasons(ofShow: 1).mapValues(\.rating) == [1: 4])
        #expect(store.seasons(ofShow: 9).isEmpty)
    }

    @Test func aRatingShowsAtOnceAndAFailedSavePutsTheOldOneBack() async {
        let store = await loadedStore()
        let revision = store.revision

        #expect(await store.save(DataFixtures.seasonRating(show: 1, season: 1, rating: 2)))
        #expect(store.seasons(ofShow: 1)[1]?.rating == 2)
        #expect(store.revision > revision)

        backend.failure = TestError()
        #expect(await !store.save(DataFixtures.seasonRating(show: 1, season: 1, rating: 5)))
        #expect(await !store.remove(showID: 1, season: 1))
        #expect(store.seasons(ofShow: 1)[1]?.rating == 2)
        #expect(store.errorMessage != nil)

        backend.failure = nil
        #expect(await store.remove(showID: 1, season: 1))
        #expect(store.rows.isEmpty)
    }

    @Test func ratingsKeptFromLastTimeShowUntilTheFirstRead() async {
        let store = SeasonRatingStore(backend: backend, userID: DataFixtures.userID)
        store.restore([DataFixtures.seasonRating(show: 5, season: 3)])
        #expect(store.seasons(ofShow: 5).count == 1)

        await store.load()
        #expect(store.seasons(ofShow: 5).isEmpty)
        store.restore([DataFixtures.seasonRating(show: 5, season: 3)])
        #expect(store.seasons(ofShow: 5).isEmpty, "what was read is never replaced by what was kept")
    }
}
