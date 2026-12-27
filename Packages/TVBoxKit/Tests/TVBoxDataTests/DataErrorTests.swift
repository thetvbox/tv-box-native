import Foundation
import Supabase
import Testing
import TVBoxCore
import TVBoxData
import TVBoxTestSupport

struct DataErrorTests {
    @Test func everyErrorHasAMessageToShow() {
        let errors: [DataError] = [
            .notConfigured, .notFound, .requestFailed(status: 502), .invalidResponse, .unreadableResponse, .needsAccount
        ]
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

    @Test func anyErrorHasASafeMessage() {
        #expect(DataError.message(for: DataError.notFound) == DataError.notFound.errorDescription)
        #expect(DataError.message(for: URLError(.notConnectedToInternet)) != DataError.message(for: TestError()))
        #expect(!DataError.message(for: TestError()).isEmpty)
        #expect(DataError.unsavedChange != DataError.unknownFailure)
    }

    @Test func onlyAMissingConnectionSaysOffline() {
        let offline = DataError.message(for: URLError(.notConnectedToInternet))
        #expect(DataError.message(for: URLError(.networkConnectionLost)) == offline)
        #expect(DataError.message(for: URLError(.timedOut)) != offline)
        #expect(DataError.message(for: URLError(.cannotFindHost)) != offline)
        #expect(DataError.message(for: URLError(.badServerResponse)) == DataError.message(for: TestError()))
    }

    @Test func cancelledWorkIsToldApartFromFailures() {
        #expect(DataError.isCancellation(CancellationError()))
        #expect(DataError.isCancellation(URLError(.cancelled)))
        #expect(!DataError.isCancellation(URLError(.timedOut)))
        #expect(!DataError.isCancellation(TestError()))
    }

    @Test func aNameTheDatabaseRefusesForItsWordingSaysSo() {
        let refused = PostgrestError(code: "23514", message: SupabaseSchema.objectionableText)
        #expect(DataError.message(for: refused) == "That name isn't allowed. Try another.")
        #expect(!SupabaseSchema.isObjectionable(PostgrestError(code: "23514", message: "another check")))
        #expect(!SupabaseSchema.isObjectionable(TestError()))
    }
}
