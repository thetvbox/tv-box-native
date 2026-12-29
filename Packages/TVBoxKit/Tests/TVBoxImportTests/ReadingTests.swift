import Foundation
import Testing
@testable import TVBoxImport

/// A stand-in for the app's eyes: each kind of picture or file reads as the text given.
struct FakeVision: DocumentVision {
    var image = ""
    var words: [PictureWords] = []
    /// How far the picture is from each poster, by its path.
    var distances: [String: Double] = [:]
    var pdf = ""
    var preview = ""

    func text(inImage data: Data) async -> PictureText {
        PictureText(lines: image.split(separator: "\n").map(String.init), words: words)
    }

    func distances(from picture: Data, to posters: [String]) async -> [String: Double] {
        distances.filter { posters.contains($0.key) }
    }

    func text(inPDF data: Data) async -> String { pdf }
    func text(previewing data: Data, named name: String) async -> String { preview }
}

struct ReadingTests {
    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: nil, subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    @Test func notesAreReadLineByLineWithShowsCarriedToTheLinesUnderThem() {
        let text = """
        • Severance
        S1E1
        S01E02-E03 on March 3, 2025
        The Bear - Season 2
        Andor 1x04–06
        Finished Slow Horses
        Seasons 1-2 of Shōgun (2024)
        Fallout
        January 5, 2025
        Silo Season 2 Episode 1
        """
        let claims = EpisodePatterns.claims(in: text, now: Date(timeIntervalSince1970: 1_800_000_000))

        let titles = ["Severance", "Severance", "The Bear", "Andor", "Slow Horses", "Shōgun", "Shōgun", "Fallout", "Silo"]
        #expect(claims.map(\.title) == titles)
        #expect(claims.map(\.span) == [
            .episodes(season: 1, first: 1, last: 1), .episodes(season: 1, first: 2, last: 3), .season(2),
            .episodes(season: 1, first: 4, last: 6), .show, .season(1), .season(2), .unspecified, .episodes(season: 2, first: 1, last: 1)
        ])
        #expect(claims[1].watchedAt != nil)
        #expect(claims[0].watchedAt == nil)
        #expect(claims[5].year == 2024)
        #expect(claims.last?.watchedAt != nil)
    }

    @Test func listHeadingsAndSentencesArentShows() {
        #expect(EpisodePatterns.claims(in: "Watched\nUp Next\n12345\n" + String(repeating: "word ", count: 30)).isEmpty)
        #expect(EpisodePatterns.claims(in: "S1E1").isEmpty)
        #expect(EpisodePatterns.spans(in: "nothing here") == nil)
    }

    @Test func tablesAreReadByTheirColumnNames() throws {
        let rows = [
            ["Series", "Season", "Episode Number", "Watched On", "Notes"],
            ["Andor", "1", "2", "2024-05-12", ""],
            ["The Bear", "1", "3-4", "45000", ""],
            ["Severance", "2", "", "", ""],
            ["Silo S1E5", "", "", "", ""],
            ["Fallout", "", "", "", ""],
            ["", "1", "1", "", ""]
        ]
        let columns = try #require(TableReader.columns(of: rows))
        let claims = TableReader.read(rows, columns: columns).claims

        #expect(columns == ColumnMap(show: 0, season: 1, episode: 2, code: nil, date: 3))
        #expect(claims.map(\.title) == ["Andor", "The Bear", "Severance", "Silo", "Fallout"])
        #expect(claims.map(\.span) == [
            .episodes(season: 1, first: 2, last: 2), .episodes(season: 1, first: 3, last: 4), .season(2),
            .episodes(season: 1, first: 5, last: 5), .unspecified
        ])
        #expect(claims[1].watchedAt.map { Calendar.localGregorian.dateComponents([.year, .month, .day, .hour], from: $0) }
            == DateComponents(year: 2023, month: 3, day: 15, hour: 0), "a day alone stays that day wherever the member is")
    }

    @Test func aColumnOfCodesIsFoundByWhatsInIt() throws {
        let rows = [["Title", "What"], ["Andor", "S01E03"], ["The Bear", "2x01"], ["Silo", "S2E1"]]
        let columns = try #require(TableReader.columns(of: rows))

        #expect(columns.code == 1)
        #expect(TableReader.read(rows, columns: columns).claims.map(\.span).last == .episodes(season: 2, first: 1, last: 1))
        #expect(TableReader.columns(of: [["Date", "Rating"], ["2024-01-01", "5"]]) == nil)
        #expect(TableReader.columns(of: []) == nil)
    }

    @Test func datesAreReadInEveryUsualWay() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(DateText.parse("2026-07-11", now: now) != nil)
        #expect(DateText.parse("2026-07-11 10:41:08", now: now) == Date(timeIntervalSince1970: 1_783_766_468))
        #expect(DateText.parse("2026-07-11T10:41:08.500Z", now: now) == Date(timeIntervalSince1970: 1_783_766_468.5))
        #expect(DateText.parse("2026-07-11T10:41:08+02:00", now: now) == Date(timeIntervalSince1970: 1_783_759_268))
        let words = try #require(DateText.parse("March 3, 2025", now: now))
        #expect(Calendar.current.dateComponents([.year, .month, .day], from: words) == DateComponents(year: 2025, month: 3, day: 3))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(DateText.parse("2023-03-15", now: now, timeZone: newYork) == Date(timeIntervalSince1970: 1_678_852_800))
        #expect(DateText.parse("45000", now: now, timeZone: newYork) == Date(timeIntervalSince1970: 1_678_852_800))
        #expect(DateText.parse("12", now: now) == nil)
        #expect(DateText.parse("2099-01-01", now: now) == nil)
        #expect(DateText.parse("  ", now: now) == nil)
        #expect(DateText.parse("no date", now: now) == nil)
    }

    @Test func otherAppsJSONBecomesATableAndHTMLBecomesText() throws {
        let json = #"{"history": [{"show": {"title": "Andor"}, "episode": {"season": 1, "number": 2}, "note": null}]}"#
        let rows = try #require(JSONTable.rows(from: Data(json.utf8)))

        #expect(rows == [["episode.number", "episode.season", "note", "show.title"], ["2", "1", "", "Andor"]])
        #expect(JSONTable.rows(from: Data("[1, 2]".utf8)) == nil)
        #expect(JSONTable.rows(from: Data("{}".utf8)) == nil)
        #expect(JSONTable.rows(from: Data("nope".utf8)) == nil)
        let html = "<html><style>p{}</style><body><p>Andor &amp; more</p><table><tr><td>Silo</td><td>S1E2</td></tr></table></body></html>"
        #expect(HTMLText.isHTML(html))
        #expect(HTMLText.plain(html).contains("Andor & more"))
        #expect(HTMLText.plain(html).contains("Silo\tS1E2"))
    }

    @Test func textIsDecodedFromAnyUsualEncodingAndBinaryIsnt() {
        #expect(TextDecoding.string(from: Data("Andor".utf8)) == "Andor")
        #expect(TextDecoding.string(from: "Shōgun".data(using: .utf16) ?? Data()) == "Shōgun")
        #expect(TextDecoding.string(from: Data([0x43, 0x61, 0x66, 0xE9])) == "Café")
        #expect(TextDecoding.string(from: Data(repeating: 0x01, count: 50)) == nil)
    }

    @Test func zipsExcelAndWordAreOpened() async throws {
        let reader = DocumentReader(vision: FakeVision(preview: "Silo S1E1"))

        guard case let .table(rows) = await reader.read(.file(name: "Watched.xlsx", data: try fixture("Watched.xlsx"))) else {
            Issue.record("Expected a table")
            return
        }
        #expect(rows.first == ["Series", "Season", "Ep", "Watched On"])
        #expect(rows.last?.prefix(3) == ["The Bear", "1", "1-2"])
        #expect(await reader.read(.file(name: "Notes.docx", data: try fixture("Notes.docx")))
            == .text("Watched this spring\nSeverance S2E1\nAndor season 1\n"))
        #expect(await reader.read(.file(name: "Stored.zip", data: try fixture("Stored.zip"))) == .text("The Bear S1E2\n"))
        guard case let .history(history) = await reader.read(.file(name: "TVTime.zip", data: try fixture("TVTime.zip"))) else {
            Issue.record("Expected TV Time's history")
            return
        }
        #expect(history.source == .tvTime)
        #expect(await reader.read(.file(name: "Empty.zip", data: try fixture("Empty.zip"))) == .text("Silo S1E1"))
        #expect(await reader.read(.file(name: "Shared.xlsx", data: try fixture("Shared.xlsx")))
            == .table([["Show", "", "Code"], ["Silo", "", "S1E2", ""]]))
        #expect(ZipArchive(Data("PK".utf8)) == nil)
        #expect(ZipArchive(Data(repeating: 0, count: 200)) == nil, "long enough, with no directory at its end")
        #expect(ZipArchive(try fixture("Stored.zip"))?.contents(of: "missing.txt") == nil)
    }

    @Test func picturesPDFsAndOtherFilesAreReadByTheAppsEyes() async {
        let reader = DocumentReader(vision: FakeVision(image: "Andor S1E1", pdf: "Silo S1E2", preview: "Fallout S1E3"))
        let pixel = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
        let png = Data(base64Encoded: pixel) ?? Data()

        let words = PictureText(lines: ["Andor S1E1"])
        #expect(await reader.read(.image(Data())) == .picture(Picture(data: Data(), text: words)))
        #expect(await reader.read(.file(name: "shot.png", data: png)) == .picture(Picture(data: png, text: words)))
        #expect(ImportInput.file(name: "shot.png", data: png).picture == png)
        #expect(ImportInput.file(name: "notes.txt", data: Data("Andor".utf8)).picture == nil)
        #expect(ImportInput.text("Andor").picture == nil)
        #expect(await reader.read(.file(name: "list.pdf", data: Data("%PDF-1.7".utf8))) == .text("Silo S1E2"))
        #expect(await reader.read(.file(name: "notes.rtf", data: Data("{\\rtf1 Andor}".utf8))) == .text("Fallout S1E3"))
        #expect(await reader.read(.file(name: "sheet.numbers", data: Data(repeating: 0x01, count: 64))) == .text("Fallout S1E3"))
        #expect(await reader.read(.text("Show,Season\nAndor,1\nSilo,2")) == .table([["Show", "Season"], ["Andor", "1"], ["Silo", "2"]]))
        #expect(await reader.read(.file(name: "page.html", data: Data("<html><p>Silo S1E1</p></html>".utf8))) == .text("\nSilo S1E1\n"))
        #expect(await reader.read(.file(name: "list.json", data: Data(#"[{"show":"Andor"}]"#.utf8))) == .table([["show"], ["Andor"]]))
        #expect(ImportDocument.text(" \n").isEmpty)
        #expect(ImportDocument.picture(Picture(data: png, text: PictureText())).isEmpty)
        #expect(ImportDocument.table([["", ""]]).isEmpty)
        #expect(!ImportDocument.table([["Andor"]]).isEmpty)
    }
}
