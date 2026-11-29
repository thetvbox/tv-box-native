import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct StreamingGuideTests {
    private func link(_ service: String, _ name: String, video: String? = nil) -> WatchLink {
        let page = URL(string: "https://\(service).example/show") ?? URL(filePath: "/")
        return WatchLink(service: service, name: name, link: page, videoLink: video.flatMap(URL.init))
    }

    @Test func aChartListsEachOfItsShowsOnce() {
        let chart = ServiceChart(
            service: "netflix",
            name: "Netflix",
            top: [ChartShow(tmdbID: 1, title: "One"), ChartShow(tmdbID: 2, title: "Two")],
            arriving: [ChartShow(tmdbID: 2, title: "Two")],
            leaving: [ChartShow(tmdbID: 3, title: "Three", date: "2026-12-05")]
        )
        #expect(chart.id == "netflix")
        #expect(chart.showIDs == [1, 2, 3])
    }

    @Test func aChartDayIsTheStartOfThatDayWhereTheMemberIs() throws {
        let day = try #require(ChartShow(tmdbID: 1, title: "One", date: "2026-12-05").day)
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour], from: day)
        #expect([parts.year, parts.month, parts.day, parts.hour] == [2026, 12, 5, 0])
        #expect(ChartShow(tmdbID: 1, title: "One").day == nil)
        #expect(ChartShow(tmdbID: 1, title: "One", date: "soon").day == nil)
    }

    @Test func playingGoesStraightToTheVideoWhenTheServiceOffersIt() {
        let netflix = link("netflix", "Netflix", video: "https://netflix.example/watch/1")
        #expect(netflix.playURL.absoluteString == "https://netflix.example/watch/1")
        #expect(link("hulu", "Hulu").playURL.absoluteString == "https://hulu.example/show")
    }

    @Test func theLinkForTheShowsServiceIsPreferredWhateverTMDBCallsIt() {
        let links = [link("apple", "Apple TV"), link("prime", "Prime Video"), link("hbo", "HBO Max"), link("disney", "Disney+")]
        #expect(WatchLink.preferred(links, streamingOn: "Amazon Prime Video")?.service == "prime")
        #expect(WatchLink.preferred(links, streamingOn: "Max")?.service == "hbo")
        #expect(WatchLink.preferred(links, streamingOn: "Disney Plus")?.service == "disney")
        #expect(WatchLink.preferred(links, streamingOn: "Apple TV+")?.service == "apple")
        #expect(WatchLink.preferred(links, streamingOn: "Peacock")?.service == "apple")
        #expect(WatchLink.preferred(links, streamingOn: nil)?.service == "apple")
        #expect(WatchLink.preferred([], streamingOn: "Netflix") == nil)
        #expect(WatchLink.matching(links, streamingOn: "Peacock") == nil, "A page that says Peacock never opens another app")
        #expect(WatchLink.matching(links, streamingOn: "Max")?.service == "hbo")
    }

    @Test func aChartShowsDetailsBecomeASummaryForItsPoster() {
        let detail = TmdbFixtures.showDetail(id: 95396, name: "Severance")
        let summary = TmdbShowSummary(detail)
        #expect(summary.id == 95396)
        #expect(summary.name == "Severance")
        #expect(summary.posterPath == detail.posterPath)
        #expect(summary.genreIDs == detail.genres.map(\.id))
    }
}

@MainActor
struct SupabaseStreamingGuideBackendTests {
    @Test func chartsComeFromTheStreamingGuideFunction() async throws {
        let chart = #"{"service":"netflix","name":"Netflix","top":[{"tmdbId":1,"title":"One"}],"arriving":[],"#
            + #""leaving":[{"tmdbId":2,"title":"Two","date":"2026-12-05"}]}"#
        let server = StubServer { _ in .json(#"{"charts":["# + chart + "]}") }
        let charts = try await SupabaseStreamingGuideBackend(client: server.makeClient()).charts(region: "US")

        #expect(charts.first?.top.first?.tmdbID == 1)
        #expect(charts.first?.leaving.first?.date == "2026-12-05")
        let request = try #require(server.requests.first)
        #expect(request.path.hasSuffix("/functions/v1/streaming-guide"))
        #expect(request.body.contains(#""action":"charts""#))
        #expect(request.body.contains(#""region":"US""#))
        #expect(!request.body.contains("showID"))
    }

    @Test func linksAskForOneShow() async throws {
        let link = #"{"service":"apple","name":"Apple TV","link":"https://tv.apple.com/show/1","#
            + #""videoLink":"https://tv.apple.com/episode/2"}"#
        let server = StubServer { _ in .json(#"{"links":["# + link + "]}") }
        let links = try await SupabaseStreamingGuideBackend(client: server.makeClient()).links(showID: 95396, region: "US")

        #expect(links.first?.playURL.absoluteString == "https://tv.apple.com/episode/2")
        let request = try #require(server.requests.first)
        #expect(request.body.contains(#""showID":95396"#))
        #expect(request.body.contains(#""action":"links""#))
    }
}
