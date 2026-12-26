import Testing
import TVBoxData
import TVBoxTestSupport

struct ResultAsyncTests {
    @Test func asynchronousWorkComesToAValueOrAnErrorToThrowLater() async throws {
        let kept = await Result { () async throws -> Int in 7 }
        #expect(try kept.get() == 7)

        let failed = await Result { () async throws -> Int in throw TestError() }
        #expect(throws: TestError.self) { try failed.get() }
    }
}
