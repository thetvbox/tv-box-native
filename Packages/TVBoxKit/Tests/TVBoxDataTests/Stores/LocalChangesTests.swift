import Testing
@testable import TVBoxData

struct LocalChangesTests {
    private func merge(_ fetched: [Int], into current: [Int], _ changes: LocalChanges<Int>, since before: LocalChanges<Int>) -> [Int] {
        changes.merging(fetched, into: current, since: before) { $0 }
    }

    @Test func aRowSavedWhileTheReadWasOutKeepsThisDevicesVersion() {
        var changes = LocalChanges<Int>()
        let before = changes
        changes.begin(1)
        changes.end(1)

        #expect(merge([2, 3], into: [1, 2], changes, since: before) == [1, 2, 3])
        #expect(merge([1, 2], into: [2], changes, since: before) == [2], "removed here, so the read doesn't bring it back")
    }

    @Test func aRowStillSavingWhenTheReadBeganOrEndedIsKept() {
        var changes = LocalChanges<Int>()
        changes.begin(1)
        let before = changes
        #expect(merge([], into: [1], changes, since: before) == [1])
        changes.end(1)
        #expect(merge([], into: [1], changes, since: before) == [1])
        #expect(merge([], into: [1], changes, since: changes) == [], "once settled, the server's word stands")
    }
}
