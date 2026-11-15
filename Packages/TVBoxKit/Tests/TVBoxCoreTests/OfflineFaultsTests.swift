import Foundation
import Testing
import TVBoxCore

struct OfflineFaultsTests {
    private func load(_ faults: OfflineFaults, kind: String = "") async throws {
        try await faults.failIfAsked(kind)
    }

    @Test func aNamedCallFailsOnceForEachTimeItIsNamed() async throws {
        let calls = ["load(_:kind:)", "load(_:kind:)", "load(_:kind:)ada"]
        let faults = OfflineFaults(arguments: calls.flatMap { ["-uitest-fail", $0] })
        await #expect(throws: URLError.self) { try await load(faults) }
        await #expect(throws: URLError.self) { try await load(faults) }
        try await load(faults)
        await #expect(throws: URLError.self) { try await load(faults, kind: "ada") }
        try await load(faults, kind: "ada")
    }

    @Test func passesAndFailuresComeInTheOrderNamed() async throws {
        let faults = OfflineFaults(arguments: ["-uitest-pass", "-uitest-pass", "-uitest-fail"].flatMap { [$0, "load(_:kind:)"] })
        try await load(faults)
        try await load(faults)
        await #expect(throws: URLError.self) { try await load(faults) }
        try await load(faults)
    }

    @Test func aCallNamedSlowWaitsOnceBeforeAnswering() async throws {
        let delay = Duration.milliseconds(200)
        let faults = OfflineFaults(arguments: ["-uitest-slow", "load(_:kind:)"], delay: delay)
        let clock = ContinuousClock()
        let slow = try await clock.measure { try await load(faults) }
        let quick = try await clock.measure { try await load(faults) }
        #expect(slow >= delay)
        #expect(quick < delay)
    }

    @Test func aCallNamedGoneFindsNothingOnce() {
        let faults = OfflineFaults(arguments: ["-uitest-gone", "fetch()"])
        #expect(faults.isGone(function: "fetch()"))
        #expect(!faults.isGone(function: "fetch()"))
        #expect(!faults.isGone(function: "other()"))
    }

    @Test func nothingFailsUnlessATestAsks() async throws {
        try await load(OfflineFaults())
        try await load(OfflineFaults(arguments: ["-uitest-fail"]))
    }
}
