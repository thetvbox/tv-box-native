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
        let client = StubServer { _ in .json("[]") }.makeClient()
        let changes = SupabaseGroupChangesBackend(client: client).changes()
        #expect(client.channels.count == 1)

        let reader = Task {
            for await _ in changes {}
        }
        reader.cancel()
        await reader.value

        while !client.channels.isEmpty { await Task.yield() }
    }
}
