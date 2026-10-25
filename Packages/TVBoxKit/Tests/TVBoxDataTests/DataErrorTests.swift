import Testing
import TVBoxData

struct DataErrorTests {
    @Test func everyErrorHasAMessageToShow() {
        let errors: [DataError] = [.notConfigured, .notFound, .requestFailed(status: 502), .invalidResponse, .unreadableResponse]
        for error in errors {
            #expect(error.errorDescription?.isEmpty == false)
        }
    }

    @Test func aFailedRequestMentionsItsStatus() {
        #expect(DataError.requestFailed(status: 502).errorDescription?.contains("502") == true)
    }

    @Test func errorsCompareByCaseAndStatus() {
        #expect(DataError.requestFailed(status: 1) != DataError.requestFailed(status: 2))
        #expect(DataError.notFound == DataError.notFound)
    }
}
