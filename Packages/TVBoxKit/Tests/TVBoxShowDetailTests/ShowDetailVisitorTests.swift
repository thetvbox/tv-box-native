import Foundation
import Testing
import TVBoxCore
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

/// Someone without an account on a show's page, and what they tapped being done once they have one.
@MainActor
struct ShowDetailVisitorTests {
    private let gate = AccountGate()
    private let show = ShowDetailHarness.show.ref

    private func visitor() async -> ShowDetailModel {
        let harness = ShowDetailHarness()
        harness.library = UserLibrary(userID: AppUser.visitor.id, backends: .visitor, gate: gate)
        return await harness.loadedModel()
    }

    /// The show opened again by a member, whose library holds the same gate.
    private func member(_ prepare: (ShowDetailHarness) -> Void = { _ in }) async -> (ShowDetailModel, ShowDetailHarness) {
        let harness = ShowDetailHarness()
        harness.library = UserLibrary(userID: harness.user.id, backends: .fakes(
            watched: harness.watched, ratings: harness.ratings, watchlist: harness.watchlist, started: harness.started,
            seasonRatings: harness.seasonRatings
        ), gate: gate)
        prepare(harness)
        return (await harness.loadedModel(), harness)
    }

    @Test func thePageLoadsWholeWithoutAnAccount() async {
        let model = await visitor()
        #expect(model.phase == .loaded)
        #expect(model.partError == nil)
        #expect(model.startOffer == .startWatching)
        #expect(model.memberRatings().isEmpty)
        #expect(!gate.isAsking)
    }

    @Test func everyChangeAsksForAnAccountAndRemembersWhatItWas() async throws {
        let model = await visitor()
        let episode = try #require(ShowDetailHarness.seasonOne.episodes.first)
        let changes: [(AccountAction, () async -> Void)] = [
            (.start, model.startWatching),
            (.save, model.toggleWatchlist),
            (.rate(4), { await model.rate(4) }),
            (.rateSeason(1, rating: 3), { await model.rateSeason(1, rating: 3) }),
            (.mark(episode, on: .now), { await model.toggleWatched(episode) }),
            (.mark(episode, on: .unknown), { await model.markWatched(episode, on: .unknown) }),
            (.markUpTo(episode), { await model.markWatchedUpTo(episode) }),
            (.markSeason(1, on: .now), { await model.markSeasonWatched(on: .now) }),
            (.markAll(on: .now), { await model.markAllWatched(on: .now) }),
            (.look, { #expect(!model.mayOpenWithAccount()) })
        ]
        for (action, change) in changes {
            gate.cancel()
            await change()
            #expect(gate.isAsking)
            #expect(gate.request == AccountGate.Request(show: show, action: action))
        }
        #expect(model.errorMessage == nil)
        #expect(model.watchedKeys.isEmpty)
    }

    @Test func aMemberIsNeverAsked() async {
        let (model, _) = await member()
        #expect(model.mayOpenWithAccount())
        await model.startWatching()
        #expect(model.tracking.isNowWatching)
        #expect(!gate.isAsking)
    }

    @Test func startingIsFinishedOnceAfterSigningIn() async {
        gate.ask(.start, for: show)
        let (model, harness) = await member()
        #expect(model.tracking.isNowWatching)
        #expect(harness.started.upserted.count == 1)
        #expect(gate.request == nil)

        await model.load()
        #expect(harness.started.upserted.count == 1)
    }

    @Test func aShowAlreadyOnTheAccountIsLeftAsItWas() async throws {
        let episode = try #require(ShowDetailHarness.seasonOne.episodes.first)
        for action in [AccountAction.start, .save, .mark(episode, on: .now), .look] {
            gate.ask(action, for: show)
            let (_, harness) = await member { $0.watch(season: 1, episode: 1) }
            #expect(harness.started.upserted.isEmpty)
            #expect(harness.watchlist.upserted.isEmpty)
            #expect(harness.watched.episodes.count == 1)
            #expect(gate.request == nil)
        }
    }

    @Test func savingRatingAndMarkingAreFinishedToo() async throws {
        let episode = try #require(ShowDetailHarness.seasonOne.episodes.dropFirst().first)
        gate.ask(.save, for: show)
        #expect(await member().0.isOnWatchlist)
        gate.ask(.rate(4), for: show)
        #expect(await member().0.myRating == 4)
        gate.ask(.rateSeason(1, rating: 3), for: show)
        #expect(await member().0.seasonRatings[1]?.rating == 3)
        gate.ask(.mark(episode, on: .now), for: show)
        #expect(await member().0.watchedKeys == [EpisodeKey(season: 1, episode: 2)])
        gate.ask(.markUpTo(episode), for: show)
        #expect(await member().0.watchedKeys.count == 2)
        gate.ask(.markSeason(2, on: .now), for: show)
        #expect(await member().0.watchedKeys == [EpisodeKey(season: 2, episode: 1)])
        gate.ask(.markAll(on: .unknown), for: show)
        #expect(await member().0.watchedKeys.count == 4)
    }

    @Test func whatWasTappedOnAnotherShowWaitsForItsOwnPage() async {
        gate.ask(.start, for: ShowRef(id: 99, name: "Andor", posterPath: nil))
        let (model, _) = await member()
        #expect(!model.tracking.isNowWatching)
        #expect(gate.request?.show.id == 99)
    }

    @Test func aPageThatDoesntLoadKeepsWhatWasTappedForTheRetry() async {
        gate.ask(.start, for: show)
        let (model, harness) = await member { harness in harness.tmdb.configure { $0.failure = .invalidResponse } }
        #expect(model.phase == .failed)
        #expect(gate.request != nil)

        harness.tmdb.configure { $0.failure = nil }
        await model.load()
        #expect(model.tracking.isNowWatching)
    }
}
