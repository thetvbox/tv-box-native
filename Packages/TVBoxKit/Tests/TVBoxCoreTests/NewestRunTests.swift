import Testing
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct NewestRunTests {
    @Test func theNewestCutsShortTheOneRunningAndSkipsTheOneWaiting() async {
        let newest = NewestRun()
        let gate = AsyncGate()
        let log = RunLog()

        async let first: Void = newest.run {
            await gate.wait()
            log.add(Task.isCancelled ? "first cut short" : "first")
        }
        await gate.arrival()
        let second = Task { await newest.run { log.add("second") } }
        await Task.yield()
        let third = Task { await newest.run { log.add("third") } }
        await Task.yield()
        await gate.open()
        await first
        await second.value
        await third.value

        #expect(log.entries == ["first cut short", "third"])
    }
}

@MainActor
private final class RunLog {
    private(set) var entries: [String] = []

    func add(_ entry: String) {
        entries.append(entry)
    }
}
