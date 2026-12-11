import Foundation
import Testing
import TVBoxData
import TVBoxHome
import TVBoxTestSupport

@MainActor
struct HomeRestoreTests {
    private let harness = HomeHarness()

    @Test func aHomeKeptFromLastLaunchShowsAtOnceAndKeepsShowingWhenTheServerFails() async {
        var kept = LibrarySnapshot()
        kept.started = [DataFixtures.started(show: HomeHarness.shogun, name: "Shōgun", at: "2026-03-01T00:00:00Z")]
        harness.library.restore(kept)
        harness.started.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .loaded, "kept rows show even though the read failed")
        #expect(model.cards.map(\.id).contains(HomeHarness.shogun))
    }

    @Test func aHomeWithNothingKeptWaitsForItsFirstRead() async {
        harness.started.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .failed)
    }
}
