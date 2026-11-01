import Foundation
import Testing
@testable import TVBoxAuth

struct PasskeyAssertionPayloadTests {
    @Test func encodesTheAssertionAsWebAuthnJSON() throws {
        let assertion = PasskeyAssertion(
            credentialID: Data([251, 255]),
            clientDataJSON: Data([1]),
            authenticatorData: Data([2]),
            signature: Data([3]),
            userHandle: Data([4])
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

        let data = try encoder.encode(PasskeyAssertionPayload(assertion))
        let json = try #require(String(bytes: data, encoding: .utf8))

        #expect(json.contains(#""id":"-_8""#))
        #expect(json.contains(#""rawId":"-_8""#))
        #expect(json.contains(#""type":"public-key""#))
        #expect(json.contains(#""clientExtensionResults":{}"#))
        #expect(json.contains(#""response":{"authenticatorData":"Ag","clientDataJSON":"AQ","signature":"Aw","userHandle":"BA"}"#))
    }
}
