import Foundation
import Testing
import TVBoxData
@testable import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailWatchesTests {
    private let show = ShowDetailHarness.showID

    @Test func eachMarkedEpisodeKeepsTheDayItWasWatched() async throws {
        let harness = ShowDetailHarness()
        harness.watched.episodes = [
            DataFixtures.episode(user: harness.user.id, show: show, season: 1, episode: 1, at: "2025-03-03T12:00:00Z"),
            DataFixtures.episode(user: harness.user.id, show: show, season: 1, episode: 2, unknown: true)
        ]
        let model = await harness.loadedModel()

        let first = try #require(model.watches[EpisodeKey(season: 1, episode: 1)])
        #expect(first.watchedAt == DataFixtures.date("2025-03-03T12:00:00Z"))
        #expect(model.watches[EpisodeKey(season: 1, episode: 2)]?.watchedAtUnknown == true)
        #expect(model.watches[EpisodeKey(season: 1, episode: 3)] == nil)
    }

    @Test func onlyUnwatchedEpisodesAfterTheNextOneCouldSpoil() async {
        let model = await ShowDetailHarness().loadedModel()
        let next = EpisodeKey(season: 1, episode: 2)
        let watched: Set = [EpisodeKey(season: 1, episode: 3)]

        #expect(!model.mightSpoil(ShowDetailHarness.seasonOne.episodes[0], after: next, watched: watched))
        #expect(!model.mightSpoil(ShowDetailHarness.seasonOne.episodes[1], after: next, watched: watched))
        #expect(!model.mightSpoil(ShowDetailHarness.seasonOne.episodes[2], after: next, watched: watched))
        #expect(model.mightSpoil(ShowDetailHarness.seasonTwo.episodes[0], after: next, watched: watched))
        #expect(!model.mightSpoil(ShowDetailHarness.seasonTwo.episodes[0], after: nil, watched: watched))

        model.reveal(ShowDetailHarness.seasonTwo.episodes[0])
        #expect(!model.mightSpoil(ShowDetailHarness.seasonTwo.episodes[0], after: next, watched: watched))
    }

    @Test func friendsWatchesLeaveOutTheMembersOwnAndStrangersAndListTheNewestFirst() async {
        let harness = ShowDetailHarness()
        let grace = UUID()
        harness.follow(grace)
        harness.watched.episodes = [
            DataFixtures.episode(user: UUID(), show: show, season: 1, episode: 1),
            DataFixtures.episode(user: harness.user.id, show: show, season: 1, episode: 1),
            DataFixtures.episode(user: DataFixtures.otherUserID, show: show, season: 1, episode: 1, at: "2025-01-01T12:00:00Z"),
            DataFixtures.episode(user: grace, show: show, season: 1, episode: 1, at: "2025-02-01T12:00:00Z"),
            DataFixtures.episode(user: grace, show: show, season: 1, episode: 2)
        ]
        let model = await harness.loadedModel()
        let group = model.groupWatches(of: ShowDetailHarness.seasonOne.episodes[0])

        #expect(group.phase == .idle)
        await group.load()

        #expect(group.phase == .loaded)
        #expect(group.watches.map(\.id) == [grace, DataFixtures.otherUserID])
        #expect(group.watches.first?.username == "ada")
        #expect(group.errorMessage == nil)
    }

    @Test func friendsWatchesSayWhyTheyDidNotLoad() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        let group = model.groupWatches(of: ShowDetailHarness.seasonOne.episodes[0])
        harness.watched.failure = TestError()

        await group.load()

        #expect(group.phase == .failed)
        #expect(group.errorMessage != nil)
        #expect(group.watches.isEmpty)
    }

    @Test func datedWatchesComeFirstThenTheUndatedOnesByName() {
        let show = ShowDetailHarness.showID
        let newer = GroupWatch(WithUser(row: DataFixtures.episode(user: UUID(), show: show, at: "2025-05-01T12:00:00Z"), username: "zed"))
        let older = GroupWatch(WithUser(row: DataFixtures.episode(user: UUID(), show: show, at: "2025-01-01T12:00:00Z"), username: "amy"))
        let undatedB = GroupWatch(WithUser(row: DataFixtures.episode(user: UUID(), show: show, unknown: true), username: "bo"))
        let undatedA = GroupWatch(WithUser(row: DataFixtures.episode(user: UUID(), show: show, unknown: true), username: nil))

        #expect([undatedB, older, undatedA, newer].sorted().map(\.username) == ["zed", "amy", "Someone", "bo"])
        #expect(undatedA.watchedAt == nil)
    }
}
