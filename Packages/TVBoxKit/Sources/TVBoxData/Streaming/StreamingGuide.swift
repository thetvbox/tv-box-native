import Foundation

/// One streaming service's charts in the member's region: its own top shows, what just arrived, and what is leaving.
public nonisolated struct ServiceChart: Decodable, Identifiable, Equatable, Sendable {
    /// The service's id, such as "netflix".
    public let service: String
    public let name: String
    public let top: [ChartShow]
    public let arriving: [ChartShow]
    public let leaving: [ChartShow]

    public var id: String { service }

    public init(service: String, name: String, top: [ChartShow], arriving: [ChartShow] = [], leaving: [ChartShow] = []) {
        self.service = service
        self.name = name
        self.top = top
        self.arriving = arriving
        self.leaving = leaving
    }

    /// Every show the chart names, each once, so their posters can be read together.
    public var showIDs: [Int] {
        var seen = Set<Int>()
        return (top + arriving + leaving).map(\.tmdbID).filter { seen.insert($0).inserted }
    }
}

/// A show on a chart, by TMDB id, with the day it arrived or leaves when that is known.
public nonisolated struct ChartShow: Decodable, Equatable, Sendable {
    public let tmdbID: Int
    public let title: String
    /// The calendar day, such as "2026-12-05".
    public let date: String?

    enum CodingKeys: String, CodingKey {
        case tmdbID = "tmdbId"
        case title, date
    }

    public init(tmdbID: Int, title: String, date: String? = nil) {
        self.tmdbID = tmdbID
        self.title = title
        self.date = date
    }

    /// The day as a date at the start of that day where the member is, or nil when it isn't known.
    public var day: Date? {
        guard let date else { return nil }
        let parts = date.split(separator: "-").compactMap { Int($0) }
        guard parts.count == DataLimits.calendarDateParts, let year = parts.first, let day = parts.last else { return nil }
        return Calendar.current.date(from: DateComponents(year: year, month: parts[1], day: day))
    }
}

/// A way to watch a show with a subscription or for free, and the links that open it in the service's app.
public nonisolated struct WatchLink: Decodable, Equatable, Sendable {
    public let service: String
    public let name: String
    public let link: URL
    public let videoLink: URL?

    public init(service: String, name: String, link: URL, videoLink: URL? = nil) {
        self.service = service
        self.name = name
        self.link = link
        self.videoLink = videoLink
    }

    /// Straight to the video when the service offers that, else the show's page, where the app picks up where you left off.
    public var playURL: URL {
        videoLink ?? link
    }

    /// The link for the service the show is known to stream on, matched loosely by name, or else the first one there is.
    public static func preferred(_ links: [WatchLink], streamingOn provider: String?) -> WatchLink? {
        matching(links, streamingOn: provider) ?? links.first
    }

    /// The link for the named service only, so a page that says where a show streams never opens a different app.
    public static func matching(_ links: [WatchLink], streamingOn provider: String?) -> WatchLink? {
        guard let provider else { return links.first }
        return links.first { isSame($0.name, provider) }
    }

    /// Whether two names are the same service's, such as "Prime Video" and "Amazon Prime Video".
    public static func isSame(_ one: String, _ other: String) -> Bool {
        let first = simplified(one), second = simplified(other)
        return first.hasPrefix(second) || second.hasPrefix(first)
    }

    /// A service's name without spaces, punctuation, or its owner's name, so "Amazon Prime Video" meets "Prime Video".
    private static func simplified(_ name: String) -> String {
        let letters = name.lowercased().filter { $0.isLetter || $0.isNumber }
        return DataLimits.serviceNamePrefixes.reduce(letters) { name, prefix in
            name.hasPrefix(prefix) && name.count > prefix.count ? String(name.dropFirst(prefix.count)) : name
        }
    }
}

/// The streaming-guide Edge Function: each service's charts and the links that open a show in its app.
public nonisolated protocol StreamingGuideBackend: Sendable {
    func charts(region: String) async throws -> [ServiceChart]
    func links(showID: Int, region: String) async throws -> [WatchLink]
}
