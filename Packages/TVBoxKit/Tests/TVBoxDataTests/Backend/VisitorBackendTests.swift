import Foundation
import Testing
import TVBoxCore
@testable import TVBoxData
import TVBoxTestSupport

/// Without an account there's nothing to read, and nothing that says it saved.
struct VisitorBackendTests {
    private let library = VisitorLibrary()
    private let shared = VisitorShared()
    private let id = UUID()
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)

    private func refuses(_ change: () async throws -> some Sendable, _ location: SourceLocation = #_sourceLocation) async {
        await #expect(throws: DataError.needsAccount, sourceLocation: location) { _ = try await change() }
    }

    @Test func everyRowOfTheLibraryIsMissing() async throws {
        #expect(try await library.fetch(userID: id, showID: 1, limit: 1).isEmpty)
        #expect(try await library.fetch(userID: id, showIDs: [1], limit: 1).isEmpty)
        #expect(try await library.fetchRecent(userID: id, datedOnly: true, limit: 1).isEmpty)
        #expect(try await library.fetchEpisodeAllUsers(showID: 1, episode: EpisodeKey(season: 1, episode: 1)).isEmpty)
        #expect(try await library.fetchShowSummaries(userID: id).isEmpty)
        #expect(try await library.fetchShowSummaries(ofMembers: [id]).isEmpty)
        #expect(try await library.fetchUndatedSummaries(userID: id).isEmpty)
        let rewatches: [ShowRewatch] = try await library.fetch(userID: id, showID: 1)
        #expect(rewatches.isEmpty)
        #expect(try await library.fetchRecent(userID: id, limit: 1).isEmpty)
        #expect(try await library.fetchLists(userID: id).isEmpty)
        #expect(try await library.fetchList(id: id) == nil)
        #expect(try await library.fetchItems(listID: id).isEmpty)
        #expect(try await library.fetchMembership(userID: id, showID: 1).isEmpty)
        #expect(try await library.fetch(userID: id, limit: 1).isEmpty)
        #expect(try await library.fetchForShows(showIDs: [1]).isEmpty)
        #expect(try await library.fetch(ofMembers: [id]).isEmpty)
    }

    @Test func nobodyFollowsAnyone() async throws {
        #expect(try await library.fetchFollowing(userID: id).isEmpty)
        #expect(try await library.fetchFollowers(userID: id).isEmpty)
        #expect(try await library.fetchFollowing(ofMembers: [id]).isEmpty)
        #expect(try await library.fetchAsked().isEmpty)
        #expect(try await library.fetchRequests().isEmpty)
        #expect(try await library.fetchList(of: id, followers: true).isEmpty)
        #expect(try await shared.fetchAll().isEmpty)
        #expect(try await shared.find("ada").isEmpty)
        #expect(try await shared.fetchCard(username: "ada") == nil)
        #expect(try await shared.fetchPopular().isEmpty)
        #expect(try await shared.fetch(userID: id) == MemberPrivacy())
        #expect(try await shared.fetchBlocked(by: id).isEmpty)
        #expect(try await shared.fetchAll(limit: 1).isEmpty)
        #expect(try await shared.fetch(showID: 1) == nil)
        #expect(try await shared.fetch(showIDs: [1]).isEmpty)
        for await _ in shared.changes() { Issue.record("Nobody's changes should be heard") }
    }

    @Test func aRowOfAnyKindIsMissingAndRefused() async throws {
        let rows = VisitorRows<WatchlistItem>()
        #expect(try await rows.fetch(userID: id, limit: 1).isEmpty)
        #expect(try await rows.fetchOne(userID: id, showID: 1) == nil)
        #expect(try await rows.fetchForShows(showIDs: [1]).isEmpty)
        #expect(try await rows.fetch(ofMembers: [id]).isEmpty)
        await refuses { try await rows.upsert(WatchlistItem.draft(userID: id, show: show, at: .now)) }
        await refuses { try await rows.delete(userID: id, showID: 1) }
    }

    @Test func nothingInTheLibrarySaves() async {
        await refuses { try await library.upsert([]) }
        await refuses { try await library.delete(userID: id, showID: 1, episodes: []) }
        await refuses { try await library.importEpisodes([]) }
        await refuses { try await library.insert(DataFixtures.rewatch(user: id, show: 1)) }
        await refuses { try await library.delete(id: id) }
        await refuses { try await library.createList(userID: id, name: "Later") }
        await refuses { try await library.deleteList(id: id) }
        await refuses { try await library.addShow(ShowListItem.draft(listID: id, show: show, at: .now)) }
        await refuses { try await library.removeShow(listID: id, showID: 1) }
        await refuses { try await library.reorderShows(listID: id, showIDs: [1]) }
        let season = SeasonRef(number: 1, name: nil)
        await refuses { try await library.upsert(SeasonRating.draft(userID: id, show: show, season: season, rating: 4, at: .now)) }
        await refuses { try await library.delete(userID: id, showID: 1, seasonNumber: 1) }
    }

    @Test func nothingBetweenMembersSaves() async {
        await refuses { try await library.ask(toFollow: id) }
        await refuses { try await library.unfollow(followerID: id, followedID: id) }
        await refuses { try await library.takeBackRequest(to: id) }
        await refuses { try await library.answerRequest(from: id, accept: true) }
        await refuses { try await library.removeFollower(id) }
        await refuses { try await shared.save(MemberPrivacy(), userID: id) }
        await refuses { try await shared.block(id, by: id) }
        await refuses { try await shared.unblock(id, by: id) }
        await refuses { try await shared.report(id, reason: .spam, details: nil) }
        let target = ReactionTarget(userID: id, key: "show-1")
        await refuses { try await shared.react(ActivityReaction(target: target, userID: id, emoji: .fire)) }
        await refuses { try await shared.removeReaction(on: target, userID: id) }
        await refuses { try await shared.set(showID: 1, provider: ProviderChoice(id: 8, name: "Netflix", logoPath: nil), memberID: id) }
        await refuses { try await shared.clear(showID: 1) }
    }

    @Test func splitSeasonsAreReadAndNeverRecorded() async throws {
        let backend = FakeSeasonSplitBackend()
        let split = SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])
        try await backend.record(showID: 1, splits: [split])
        let splits = VisitorSeasonSplits(reading: backend)
        #expect(try await splits.fetch(showID: 1) == [split])
        #expect(try await splits.fetch(showIDs: [1]) == [1: [split]])
        try await splits.record(showID: 2, splits: [split])
        #expect(try await backend.fetch(showID: 2).isEmpty)
    }
}
