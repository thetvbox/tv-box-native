import Foundation
import Synchronization
import Testing
import TVBoxData
@testable import TVBoxShowDetail
import TVBoxTestSupport

final class FakeCatchUpWriter: CatchUpWriter {
    let drafts: [String]
    let failure: (any Error)?
    private let asked = Mutex<[String]>([])

    init(drafts: [String] = ["You met", "You met Mark."], failure: (any Error)? = nil) {
        self.drafts = drafts
        self.failure = failure
    }

    var isAvailable: Bool { true }

    var prompts: [String] { asked.withLock { $0 } }

    func write(prompt: String, instructions: String) -> AsyncThrowingStream<String, any Error> {
        asked.withLock { $0.append(prompt) }
        let drafts = drafts
        let failure = failure
        return AsyncThrowingStream { continuation in
            for draft in drafts { continuation.yield(draft) }
            continuation.finish(throwing: failure)
        }
    }
}

@MainActor
struct CatchUpTests {
    private let harness = ShowDetailHarness()

    @Test func catchMeUpIsOfferedOnlyOnceSomethingIsWatchedWhereAModelCanWrite() async {
        harness.watch(season: 1, episode: 1)
        let unavailable = harness.model()
        await unavailable.load()
        #expect(!unavailable.canCatchUp)

        let writer = FakeCatchUpWriter()
        let available = harness.model(catchUp: writer)
        #expect(available.canCatchUp, "the show is known from the page before, so it's offered from the first frame")
    }

    @Test func theRetellingStopsAtTheFurthestEpisodeWatched() async {
        let model = harness.model(catchUp: FakeCatchUpWriter())
        #expect(model.lastWatched == nil)
        harness.watch(season: 1, episode: 2)
        harness.watch(season: 2, episode: 1)
        await model.load()

        #expect(model.lastWatched == EpisodeKey(season: 2, episode: 1))
    }

    @Test func theRetellingStreamsInFromTheWatchedEpisodesOldestFirst() async {
        harness.watch(season: 2, episode: 1)
        harness.watch(season: 1, episode: 2)
        let writer = FakeCatchUpWriter()
        let model = harness.model(catchUp: writer)
        await model.load()
        let catchUp = model.makeCatchUp()

        await catchUp.write()

        #expect(catchUp.phase == .written)
        #expect(catchUp.text == "You met Mark.")
        #expect(catchUp.lastEpisode == EpisodeKey(season: 2, episode: 1))
        #expect(catchUp.showName == "Severance")
        let prompt = writer.prompts.first ?? ""
        #expect(prompt.contains("S1 E2 “Episode 2”: No summary."))
        #expect(prompt.components(separatedBy: "\n").suffix(2).map { String($0.prefix(5)) } == ["S1 E2", "S2 E1"])
        #expect(!prompt.contains("S1 E1"))
    }

    @Test func aRetellingThatCantBeWrittenSaysSo() async {
        harness.watch(season: 1, episode: 1)
        let failing = harness.model(catchUp: FakeCatchUpWriter(failure: TestError()))
        await failing.load()
        let catchUp = failing.makeCatchUp()
        await catchUp.write()
        #expect(catchUp.phase == .failed)
        #expect(catchUp.failure == .writerFailed)

        let silent = harness.model(catchUp: FakeCatchUpWriter(drafts: []))
        await silent.load()
        let empty = silent.makeCatchUp()
        await empty.write()
        #expect(empty.phase == .failed)
        #expect(empty.failure == .writerFailed)
    }

    @Test func nothingWatchedOrSeasonsThatWontLoadFail() async {
        let model = harness.model(catchUp: FakeCatchUpWriter())
        await model.load()
        let nothing = model.makeCatchUp()
        await nothing.write()
        #expect(nothing.phase == .failed)
        #expect(nothing.failure == .nothingWatched)

        let watching = ShowDetailHarness()
        watching.watch(season: 1, episode: 1)
        watching.tmdb.configure { $0.seasons = [:] }
        let unreadable = watching.model(catchUp: FakeCatchUpWriter())
        await unreadable.load()
        let catchUp = unreadable.makeCatchUp()
        await catchUp.write()
        #expect(catchUp.phase == .failed)
        #expect(catchUp.failure == .episodesDidNotLoad)
    }

    @Test func aRetellingCancelledPartWaySaysNothingWentWrong() async {
        let watching = ShowDetailHarness()
        watching.watch(season: 1, episode: 1)
        watching.watch(season: 2, episode: 1)
        let model = watching.model(catchUp: FakeCatchUpWriter(failure: CancellationError()))
        await model.load()
        let writing = model.makeCatchUp()
        await writing.write()
        #expect(writing.failure == nil)

        // The season before the current one is read only now, so this read is the one cancelled.
        watching.tmdb.configure { $0.thrown = CancellationError() }
        let reading = model.makeCatchUp()
        await reading.write()
        #expect(reading.failure == nil)
    }

    @Test func thePromptIncludesTheShowsOverviewWhenThereIsOne() {
        let prompt = CatchUpPrompt.prompt(showName: "Lost", overview: "A plane crashes.", episodes: [])

        #expect(prompt.contains("About the show: A plane crashes."))
        #expect(!CatchUpPrompt.instructions.isEmpty)
        #expect(NoCatchUpWriter().isAvailable == false)
    }

    @Test func noWriterWritesNothing() async throws {
        var drafts: [String] = []
        for try await draft in NoCatchUpWriter().write(prompt: "", instructions: "") { drafts.append(draft) }
        #expect(drafts.isEmpty)
    }

    @Test func aRetellingClosedWhileItReadsSaysNothing() async {
        let catchUp = CatchUpModel(showName: "Severance", overview: nil, writer: FakeCatchUpWriter()) { throw CancellationError() }

        await catchUp.write()

        #expect(catchUp.phase == .reading)
    }
}
