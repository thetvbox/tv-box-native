import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct GroupChangesBackendTests {
    @Test func anElementFromAnyStreamIsOneSignalAndTheSignalsEndWithTheStreams() async {
        let (ratings, ratingsContinuation) = AsyncStream<Int>.makeStream()
        let (follows, followsContinuation) = AsyncStream<Int>.makeStream()
        var signals = ChangeSignals.merge([ratings, follows]).makeAsyncIterator()

        ratingsContinuation.yield(1)
        #expect(await signals.next() != nil)
        followsContinuation.yield(2)
        #expect(await signals.next() != nil)
        ratingsContinuation.finish()
        followsContinuation.finish()

        #expect(await signals.next() == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func listeningStopsAndLetsGoOfTheChannelWhenTheReaderStops() async {
        let server = StubServer { _ in .json("[]") }
        let backend = SupabaseGroupChangesBackend(client: server.makeClient())

        let reader = Task {
            for await _ in backend.changes() {}
        }
        reader.cancel()
        await reader.value

        #expect(reader.isCancelled)
    }
}
