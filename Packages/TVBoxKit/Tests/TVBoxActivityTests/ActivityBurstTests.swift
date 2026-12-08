import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ActivityBurstTests {
    private let me = DataFixtures.userID
    private let adaID = UUID()
    private let graceID = UUID()
    private let now = DataFixtures.date("2026-06-01T12:00:00Z")
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let followsBackend = FakeFollowsBackend()
    private let membersBackend = FakeMembersBackend()

    init() {
        membersBackend.members = [
            DataFixtures.member(id: me, username: "me"),
            DataFixtures.member(id: adaID, username: "ada", firstName: "Ada"),
            DataFixtures.member(id: graceID, username: "grace", firstName: "Grace")
        ]
        ratings.rows = [
            DataFixtures.showRating(user: graceID, show: 1, name: "Andor", rating: 4, at: "2026-06-01T11:00:00Z"),
            DataFixtures.showRating(user: graceID, show: 2, name: "Severance", rating: 5, at: "2026-06-01T10:59:00Z"),
            DataFixtures.showRating(user: graceID, show: 3, name: "Lost", rating: 3, at: "2026-06-01T10:58:00Z"),
            DataFixtures.showRating(user: adaID, show: 4, name: "The Bear", rating: 4, at: "2026-06-01T10:00:00Z"),
            DataFixtures.showRating(user: graceID, show: 5, name: "Hacks", rating: 4, at: "2026-06-01T09:00:00Z")
        ]
        followsBackend.follows = [
            DataFixtures.follow(follower: me, followed: graceID),
            DataFixtures.follow(follower: me, followed: adaID)
        ]
    }

    private func loadedModel() async -> ActivityModel {
        let library = LibraryBackends(
            watched: FakeWatchedBackend(), ratings: ratings, watchlist: FakeShowRowBackend(), started: FakeShowRowBackend(),
            dismissed: FakeShowRowBackend(), dropped: FakeShowRowBackend(), rewatches: FakeRewatchBackend(),
            lists: FakeListsBackend(), follows: followsBackend
        )
        let catalog = ShowCatalog(tmdb: FakeTmdbService(), tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let services = ActivityServices(
            library: library, seasonRatings: FakeSeasonRatingBackend(), members: membersBackend, changes: FakeGroupChangesBackend(),
            catalog: catalog
        )
        let now = now
        let model = ActivityModel(
            services: services,
            follows: FollowStore(backend: followsBackend, userID: me),
            seen: ActivitySeenStore(defaults: UserDefaults(suiteName: "ActivityBurstTests.\(UUID().uuidString)") ?? .standard, userID: me),
            userID: me,
            clock: ActivityClock(calendar: .utc, now: { now }, sleep: { _ in })
        )
        await model.load()
        return model
    }

    @Test func aRunOfRatingsByOnePersonReadsAsOneLineAndAShortRunStaysApart() async throws {
        let model = await loadedModel()
        let entries = try #require(model.days.first?.entries)

        #expect(entries.count == 3)
        guard case .burst(let burst) = entries.first else {
            Issue.record("Grace's three ratings in a row should read as one line")
            return
        }
        #expect(burst.events.map(\.showName) == ["Andor", "Severance", "Lost"])
        #expect(burst.actorID == graceID)
        #expect(!burst.finished)
        #expect(burst.averageRating == 4)
        #expect(burst.at == DataFixtures.date("2026-06-01T11:00:00Z"))
        #expect(burst.id.hasPrefix("burst-"))
        #expect(entries.dropFirst().map(\.id) == model.days.first?.items.suffix(2).map(\.id))
    }

    @Test func showingOnlyOnePersonNarrowsTheFeedAndNilShowsEveryoneAgain() async {
        let model = await loadedModel()

        model.show(only: adaID)
        #expect(model.days.flatMap(\.items).count == 1)
        #expect(model.isFiltering)
        model.show(only: nil)
        #expect(!model.isFiltering)
        #expect(model.days.flatMap(\.items).count == ratings.rows.count)
    }

    @Test func clearingGenresLeavesThePickedPersonAlone() async {
        let model = await loadedModel()
        model.show(only: graceID)
        model.toggle(genre: 18)

        model.clearGenres()

        #expect(model.selectedGenres.isEmpty)
        #expect(model.selectedPeople == [graceID])
    }

    @Test func aBurstWithNoRatingsHasNoAverage() {
        let burst = ActivityBurst(events: [])
        #expect(burst.averageRating == nil)
        #expect(burst.actorID == nil)
        #expect(burst.at == nil)
        #expect(!burst.finished)
        #expect(burst.id == "burst-")
    }
}
