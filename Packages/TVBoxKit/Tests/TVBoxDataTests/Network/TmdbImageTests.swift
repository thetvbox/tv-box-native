import Foundation
import Testing
import TVBoxData

struct TmdbImageTests {
    @Test func buildsUrlsOnTheImageCDN() {
        #expect(TmdbImage.url("/a.jpg", size: .w500)?.absoluteString == "https://image.tmdb.org/t/p/w500/a.jpg")
        #expect(TmdbImage.url("/a.jpg", size: .original)?.absoluteString == "https://image.tmdb.org/t/p/original/a.jpg")
    }

    @Test func aMissingPathHasNoUrl() {
        #expect(TmdbImage.url(nil, size: .w92) == nil)
        #expect(TmdbImage.portrait("/a.jpg")?.absoluteString == "https://image.tmdb.org/t/p/w185/a.jpg")
        #expect(TmdbImage.poster(nil) == nil)
    }

    @Test func eachKindHasItsOwnDefaultSize() {
        #expect(TmdbImage.poster("/a.jpg")?.absoluteString.contains("/w342/") == true)
        #expect(TmdbImage.backdrop("/a.jpg")?.absoluteString.contains("/w1280/") == true)
        #expect(TmdbImage.still("/a.jpg")?.absoluteString.contains("/w300/") == true)
        #expect(TmdbImage.providerLogo("/a.jpg")?.absoluteString.contains("/w92/") == true)
    }

    @Test func aSizeCanBeChosen() {
        #expect(TmdbImage.poster("/a.jpg", size: .w780)?.absoluteString.contains("/w780/") == true)
        #expect(TmdbImage.backdrop("/a.jpg", size: .w780)?.absoluteString.contains("/w780/") == true)
        #expect(TmdbImage.still("/a.jpg", size: .w780)?.absoluteString.contains("/w780/") == true)
        #expect(TmdbImage.providerLogo("/a.jpg", size: .w154)?.absoluteString.contains("/w154/") == true)
    }
}

struct RegionResolverTests {
    @Test func usesTheLocalesRegion() {
        #expect(RegionResolver.current(locale: Locale(identifier: "en_GB")) == "GB")
    }

    @Test func fallsBackToTheUnitedStates() {
        #expect(RegionResolver.current(locale: Locale(identifier: "en")) == "US")
    }

    @Test func ignoresRegionsThatAreNotTwoLetters() {
        #expect(RegionResolver.current(locale: Locale(identifier: "es_419")) == "US")
        #expect(RegionResolver.current(locale: Locale(identifier: "en_001")) == "US")
        #expect(RegionResolver.current(locale: Locale(identifier: "es_MX")) == "MX")
    }

    @Test func theDefaultReadsTheCurrentLocale() {
        #expect(!RegionResolver.current().isEmpty)
    }
}
