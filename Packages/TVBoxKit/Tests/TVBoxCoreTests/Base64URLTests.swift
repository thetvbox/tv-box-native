import Foundation
import Testing
@testable import TVBoxCore

struct Base64URLTests {
    @Test func encodingUsesUrlSafeAlphabetWithoutPadding() {
        #expect(Data([0xfb, 0xff, 0xfe]).base64URLEncodedString == "-__-")
        #expect(Data([1, 2]).base64URLEncodedString == "AQI")
    }

    @Test func decodingRestoresMissingPadding() {
        #expect(Data(base64URLEncoded: "-__-") == Data([0xfb, 0xff, 0xfe]))
        #expect(Data(base64URLEncoded: "AQI") == Data([1, 2]))
    }

    @Test func decodingRejectsInvalidInput() {
        #expect(Data(base64URLEncoded: "***") == nil)
    }
}
