import Testing
@testable import TVBoxCore

struct CryptoNonceTests {
    private static let nonceLength = 32

    @Test func nonceHasTheRequestedLengthAndOnlyCharsetCharacters() {
        let nonce = CryptoNonce.randomNonceString(length: Self.nonceLength)
        #expect(nonce.count == Self.nonceLength)
        #expect(nonce.allSatisfy { CoreConstants.nonceCharset.contains($0) })
    }

    @Test func noncesDiffer() {
        #expect(CryptoNonce.randomNonceString(length: Self.nonceLength) != CryptoNonce.randomNonceString(length: Self.nonceLength))
    }

    @Test func sha256MatchesKnownVector() {
        #expect(CryptoNonce.sha256("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }
}
