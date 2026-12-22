import Foundation
import Testing
@testable import TVBoxCore

struct SampleNamesTests {
    private let catalog = Data("""
    {"shows": [{"name": "Andor", "first_air_date": null, "genres": [{"id": 18, "name": "Drama"}],
    "episodes": [{"name": "Kassa", "episode_number": 1}]}]}
    """.utf8)

    @Test func namesStayAsWrittenUnlessLongOnesAreAskedFor() {
        #expect(!SampleNames.areLong)
        #expect(SampleNames.person("Ada") == "Ada")
        #expect(SampleNames.username("ada") == "ada")
        #expect(SampleNames.list("Binges") == "Binges")
        #expect(SampleNames.show("Andor") == "Andor")
        #expect(SampleNames.catalog(catalog) == catalog)
    }

    @Test func longNamesStartWithTheShortOnes() {
        for (short, long) in [
            ("Ada", SampleNames.person("Ada", long: true)),
            ("ada", SampleNames.username("ada", long: true)),
            ("Binges", SampleNames.list("Binges", long: true)),
            ("Andor", SampleNames.show("Andor", long: true))
        ] {
            #expect(long.hasPrefix(short))
            #expect(long.count > short.count)
        }
    }

    @Test func aLongCatalogRenamesItsShowsAndEpisodesButNotGenres() throws {
        let text = try #require(String(data: SampleNames.catalog(catalog, long: true), encoding: .utf8))
        #expect(text.contains("Andor: The Rings of Power"))
        #expect(text.contains("Kassa and the Night That Changed Everything"))
        #expect(text.contains("\"Drama\""))
    }

    @Test func aCatalogThatIsNotJSONIsLeftAlone() {
        let words = Data("not json".utf8)
        #expect(SampleNames.catalog(words, long: true) == words)
    }
}
