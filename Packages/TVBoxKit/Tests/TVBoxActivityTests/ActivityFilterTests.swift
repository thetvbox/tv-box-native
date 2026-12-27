import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

extension ActivityModelTests {
    @Test func pickingAPersonNarrowsTheFeedAndTheShelfAndUnfollowingDropsThem() async {
        let model = await modelFollowingBoth()

        model.choose(person: adaID)

        #expect(model.person == adaID)
        #expect(showNames(model) == ["Severance", "Lost"])
        #expect(model.watching.map(\.userID) == [adaID])
        await model.unfollow(DataFixtures.member(id: adaID, username: "ada"))
        #expect(model.person == nil)
        model.choose(person: graceID)
        model.choose(person: nil)
        #expect(model.person == nil)
    }

    @Test func aKindOfActivityShowsOnlyThatAndIsOfferedOnlyWhenThereIsSome() async {
        let model = await modelFollowingBoth()
        #expect(model.kinds == ActivityKind.allCases)

        model.choose(kind: .rated)
        #expect(showNames(model) == ["Andor", "Severance"])
        #expect(model.watching.isEmpty)
        model.choose(kind: .finished)
        #expect(showNames(model) == ["Lost"])
        model.choose(kind: .followed)
        #expect(showNames(model).isEmpty)
        #expect(model.itemIDs.count == 1)
        model.choose(kind: .watching)
        #expect(model.days.isEmpty)
        #expect(model.watching.count == 2)
        model.choose(kind: .finished)
        #expect(model.kind.id == .finished)

        model.choose(person: graceID)
        #expect(model.kinds == [.everything, .watching, .rated])
        #expect(model.kind == .everything, "Grace finished nothing, so the feed isn't left empty")
    }

    @Test func peopleWhoDidSomethingSinceTheLastVisitAreMarked() async {
        defaults.set(DataFixtures.date("2026-06-01T09:00:00Z"), forKey: ActivityConstants.lastSeenKey(for: me))
        let model = await modelFollowingBoth()
        #expect(model.peopleWithNews.isEmpty)

        model.beginVisit()

        #expect(model.peopleWithNews == [graceID])
    }

    @Test func genresNarrowOnlyThePageOfWhatsBeingWatchedAndCountItsShows() async {
        let model = await modelFollowingBoth()

        #expect(model.genres.map(\.genre.name) == ["Drama", "Comedy"])
        #expect(model.genres.first?.count == 2)
        model.choose(genre: Self.comedy.id)

        #expect(model.watchingPage.map(\.activity.showName) == ["The Bear"])
        #expect(model.watching.count == 2)
        #expect(showNames(model).count == 3)
        model.choose(person: adaID)
        #expect(model.genre == nil)
        model.choose(genre: Self.drama.id)
        #expect(model.genre == Self.drama.id)
        model.choose(genre: nil)
        #expect(model.watchingPage.map(\.activity.showName) == ["Shōgun"])
    }

    @Test func unfollowingThePickedPersonDropsThemFromTheFilter() async throws {
        let model = await loadedModel()
        model.choose(person: graceID)
        #expect(model.person == graceID)

        await model.unfollow(try #require(model.member(graceID)))

        #expect(model.person == nil)
        #expect(model.days.isEmpty)
        #expect(model.isEmpty)
    }
}
