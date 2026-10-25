import Testing
@testable import TVBoxCore

struct BackendErrorTests {
    @Test func serverMessageIsTheErrorDescription() {
        #expect(BackendError.server("nope").errorDescription == "nope")
    }
}
