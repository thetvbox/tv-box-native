import Foundation
import Testing
import TVBoxCore

struct OfflineMessageTests {
    @Test func onlyALostConnectionGetsTheOfflineMessage() {
        #expect(OfflineMessage.text(for: URLError(.notConnectedToInternet)) != nil)
        #expect(OfflineMessage.text(for: URLError(.timedOut)) != nil)
        #expect(OfflineMessage.text(for: URLError(.badServerResponse)) == nil)
        #expect(OfflineMessage.text(for: CancellationError()) == nil)
    }
}
