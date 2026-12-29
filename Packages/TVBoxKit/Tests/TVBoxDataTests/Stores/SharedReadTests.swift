import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SharedReadTests {
    @Test func aReadAskedForAfreshStartsOnceTheOneUnderWayIsDone() async {
        let (read, gate) = (SharedRead(), AsyncGate())
        var runs = 0
        let first = Task {
            await read.run(.unlessRecent) {
                await gate.wait()
                runs += 1
                return true
            }
        }
        await gate.arrival()
        let again = Task { await read.run(.always) { runs += 1; return true } }
        await gate.open()
        await first.value
        await again.value

        #expect(runs == 2)
    }

    @Test func aReadFinishesWhenThePageThatAskedIsLeft() async {
        let (read, gate) = (SharedRead(), AsyncGate())
        var wasCancelled = true
        let page = Task {
            await read.run(.unlessRecent) {
                await gate.wait()
                wasCancelled = Task.isCancelled
                return true
            }
        }
        await gate.arrival()
        page.cancel()
        await gate.open()
        await page.value

        #expect(!wasCancelled)
    }

    @Test func aReadFromAWhileAgoIsntRecent() async {
        let read = SharedRead(recent: .zero)
        var runs = 0
        for _ in 1...2 { await read.run(.unlessRecent) { runs += 1; return true } }

        #expect(runs == 2)
    }
}
