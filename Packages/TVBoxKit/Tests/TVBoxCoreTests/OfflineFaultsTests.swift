import Foundation
import Testing
import TVBoxCore

struct OfflineFaultsTests {
    private func load(_ faults: OfflineFaults, kind: String = "") throws {
        try faults.failIfAsked(kind)
    }

    @Test func aNamedCallFailsOnceForEachTimeItIsNamed() throws {
        let calls = ["load(_:kind:)", "load(_:kind:)", "load(_:kind:)ada"]
        let faults = OfflineFaults(arguments: calls.flatMap { ["-uitest-fail", $0] })
        #expect(throws: URLError.self) { try load(faults) }
        #expect(throws: URLError.self) { try load(faults) }
        try load(faults)
        #expect(throws: URLError.self) { try load(faults, kind: "ada") }
        try load(faults, kind: "ada")
    }

    @Test func nothingFailsUnlessATestAsks() throws {
        try load(OfflineFaults())
        try load(OfflineFaults(arguments: ["-uitest-fail"]))
    }
}
