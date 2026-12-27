import Foundation
import Observation
import TVBoxData

/// What TV Box as a whole is watching, once enough members watch the same shows, and what's trending everywhere.
@MainActor
@Observable
public final class TrendingModel {
    public private(set) var popular: [PopularShow] = []
    public private(set) var everywhere: [TmdbShowSummary] = []
    /// Where each show streams, for the mark on its poster.
    public private(set) var badges: [Int: ResolvedProvider] = [:]
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    @ObservationIgnored private let backend: any PopularShowsBackend
    @ObservationIgnored private let tmdb: any TmdbService
    @ObservationIgnored private let streaming: StreamingResolver
    @ObservationIgnored private let region: String

    public init(backend: any PopularShowsBackend, tmdb: any TmdbService, streaming: StreamingResolver, region: String) {
        self.backend = backend
        self.tmdb = tmdb
        self.streaming = streaming
        self.region = region
    }

    /// What to offer someone with no shows yet: TV Box's own popular shows, then what's trending everywhere, each once.
    public var firstShows: [TmdbShowSummary] {
        var seen = Set<Int>()
        return (popular.map { TmdbShowSummary($0.ref) } + everywhere).filter { seen.insert($0.id).inserted }
    }

    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        await refresh()
    }

    /// Reads both lists again; the page only fails when neither came, and keeps what it had.
    public func refresh() async {
        async let ours = Result { try await self.backend.fetchPopular() }
        async let theirs = Result { try await self.tmdb.trendingShows() }
        let (popularRead, trendingRead) = await (ours, theirs)
        if let shows = try? popularRead.get() {
            popular = shows.count >= ActivityConstants.fewestPopular ? shows : []
        }
        if let shows = try? trendingRead.get() { everywhere = shows }
        errorMessage = nil
        guard case .failure(let error) = trendingRead, everywhere.isEmpty, popular.isEmpty else {
            phase = .loaded
            await learnWhereTheyStream()
            return
        }
        if DataError.isCancellation(error) {
            phase = .idle
        } else {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }

    private func learnWhereTheyStream() async {
        let missing = Set(popular.map(\.showID) + everywhere.map(\.id)).filter { badges[$0] == nil }
        guard !missing.isEmpty else { return }
        badges.merge(await streaming.platforms(for: missing.sorted(), region: region)) { _, new in new }
    }
}
