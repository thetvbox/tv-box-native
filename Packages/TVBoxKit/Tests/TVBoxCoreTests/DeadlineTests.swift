import Foundation
import Testing
@testable import TVBoxCore

struct DeadlineTests {
    private static let generous = Duration.seconds(5)
    private static let tight = Duration.milliseconds(10)

    @Test func workThatFinishesInTimeReturnsItsValue() async throws {
        let value = try await Deadline.run(within: Self.generous) { 42 }
        #expect(value == 42)
    }

    @Test func workThatFailsInTimeThrowsItsOwnError() async {
        await #expect(throws: BackendError.server("nope")) {
            try await Deadline.run(within: Self.generous) { throw BackendError.server("nope") }
        }
    }

    @Test func workThatHangsPastTheDeadlineIsAbandoned() async {
        await #expect(throws: Deadline.Missed()) {
            try await Deadline.run(within: Self.tight) { try await Task.sleep(for: Self.generous) }
        }
    }
}
