import Foundation
import Testing
@testable import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

/// A page opened on a show another screen already read, which has to be whole from its first frame.
@MainActor
struct ShowDetailOpeningTests {
    private static let logo = TmdbLogo(filePath: "/logo.png", aspectRatio: 3.0)

    @Test func aShowAlreadyReadOpensFinished() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { $0.logos[ShowDetailHarness.showID] = Self.logo }
        harness.watch(season: 1, episode: 1)
        _ = await harness.loadedModel()

        let model = harness.model(provider: ResolvedProvider(name: "Apple TV+", logoPath: "/apple.png"))

        #expect(model.phase == .loaded)
        #expect(model.show?.name == "Severance")
        #expect(model.logo == Self.logo)
        #expect(model.selectedSeason == 1)
        #expect(model.nextUp?.key == EpisodeKey(season: 1, episode: 2))
        #expect(model.provider?.name == "Apple TV+")
        #expect(model.watchOffer != .loading)
    }

    @Test func aShowNobodyHasReadWaitsForItsFirstRead() {
        let model = ShowDetailHarness().model()

        #expect(model.phase == .idle)
        #expect(model.watchOffer == .loading)
    }

    @Test func aFinishedPageStaysUpWhenReadingItAgainFails() async {
        let harness = ShowDetailHarness()
        _ = await harness.loadedModel()
        harness.tmdb.configure { $0.failure = .notFound }
        let model = harness.model()

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.partError != nil)
    }

    @Test func aFinishedPageStaysUpWhenReadingItAgainIsCutShort() async {
        let harness = ShowDetailHarness()
        _ = await harness.loadedModel()
        harness.tmdb.configure { $0.thrown = CancellationError() }
        let model = harness.model()

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.partError == nil)
    }

    @Test func comingBackToAPageReadsNothingAgain() async {
        let harness = ShowDetailHarness()
        let model = harness.model()
        await model.loadOnce()
        let calls = harness.tmdb.seasonCalls.count

        await model.loadOnce()

        #expect(harness.tmdb.seasonCalls.count == calls)
    }

    @Test func aShowKnownBeforeItsEpisodesLeadsWithWhatItsFirstDaySays() async throws {
        let harness = ShowDetailHarness()
        _ = try await harness.catalog.showDetail(id: ShowDetailHarness.showID)
        let model = harness.model()

        #expect(model.step == .loading)
        #expect(model.startOffer == .startWatching)
    }
}
