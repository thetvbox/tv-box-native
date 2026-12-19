import Foundation

/// One thing the member says they watched, as written, before TMDB confirms the show and its episodes.
public nonisolated struct WatchClaim: Equatable, Sendable {
    /// How much of the show the claim covers.
    public enum Span: Equatable, Sendable {
        /// A run of one season's episodes, such as S1 E1–8, or one episode when first and last match.
        case episodes(season: Int, first: Int, last: Int)
        /// Every aired episode of a season.
        case season(Int)
        /// Every aired episode of the show.
        case show
        /// The show was named with no episodes, such as a title in a screenshot.
        case unspecified
    }

    public let title: String
    /// The show's first year when the source gave one, to tell remakes apart.
    public let year: Int?
    public let span: Span
    public let watchedAt: Date?

    public init(title: String, year: Int? = nil, span: Span, watchedAt: Date? = nil) {
        self.title = title
        self.year = year
        self.span = span
        self.watchedAt = watchedAt
    }
}

/// Which column of a table holds what, counted from zero.
public nonisolated struct ColumnMap: Equatable, Sendable {
    public var show: Int
    public var season: Int?
    public var episode: Int?
    /// A column of codes such as "S01E02" holding season and episode together.
    public var code: Int?
    public var date: Int?
    /// False when the first row is already data rather than column names.
    public var hasHeader: Bool

    public init(show: Int, season: Int? = nil, episode: Int? = nil, code: Int? = nil, date: Int? = nil, hasHeader: Bool = true) {
        self.show = show
        self.season = season
        self.episode = episode
        self.code = code
        self.date = date
        self.hasHeader = hasHeader
    }
}

/// What reads meaning into a table or free text; Apple Intelligence where the device has it, TV Box's own rules everywhere.
public protocol HistoryInterpreter: Sendable {
    /// Which columns hold what, for a table whose column names TV Box didn't recognize; nil when it can't tell.
    func columns(of rows: [[String]]) async -> ColumnMap?
    /// The watches in a stretch of free text, such as notes or what a screenshot says.
    func claims(in text: String) async -> [WatchClaim]
}
