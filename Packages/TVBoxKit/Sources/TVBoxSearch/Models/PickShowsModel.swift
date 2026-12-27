import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// Picking the shows someone is watching right after they join: popular ones, or any found by name, started together.
@MainActor
@Observable
public final class PickShowsModel {
    /// The shows picked so far, in the order they were tapped.
    public private(set) var picked: [ShowRef]
    public private(set) var phase: LoadPhase = .idle
    public private(set) var searchedQuery = ""
    public private(set) var searchError: String?
    public private(set) var saveError: String?
    public private(set) var isSaving = false
    private var results: [TmdbShowSummary] = []
    /// Every show picked this time, so one found by searching keeps its place once the search is cleared.
    private var found: [TmdbShowSummary]

    @ObservationIgnored private let tmdb: any TmdbService
    @ObservationIgnored private let library: UserLibrary
    @ObservationIgnored private let pause: Duration

    /// `cameFor` is the show someone signed up to start, which is picked already.
    public init(tmdb: any TmdbService, library: UserLibrary, cameFor: ShowRef? = nil, pause: Duration = SearchConstants.typingPause) {
        self.tmdb = tmdb
        self.library = library
        self.pause = pause
        picked = [cameFor].compactMap(\.self)
        found = [cameFor].compactMap(\.self).map(TmdbShowSummary.init)
    }

    public func isPicked(_ showID: Int) -> Bool {
        picked.contains { $0.id == showID }
    }

    /// Picks a show, or puts it back.
    public func toggle(_ show: TmdbShowSummary) {
        saveError = nil
        if isPicked(show.id) {
            picked.removeAll { $0.id == show.id }
        } else {
            picked.append(show.ref)
            if !found.contains(where: { $0.id == show.id }) { found.append(show) }
        }
    }

    /// The shows to pick from: what the search found, or the popular ones after any picked that aren't among them.
    public func shows(besides popular: [TmdbShowSummary]) -> [TmdbShowSummary] {
        guard searchedQuery.isEmpty else { return results }
        let known = Set(popular.map(\.id))
        return found.filter { !known.contains($0.id) } + popular
    }

    /// Searches once typing rests; the task calling this is cancelled by the next letter, so only the latest search lands.
    public func search(_ typed: String) async {
        let query = typed.trimmed
        guard query != searchedQuery || phase == .failed else { return }
        guard !query.isEmpty else {
            searchedQuery = ""
            phase = .idle
            return
        }
        do {
            try await Task.sleep(for: pause)
            phase = .loading
            let shows = try await tmdb.searchShows(query: query)
            try Task.checkCancellation()
            results = shows
            searchedQuery = query
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            results = []
            searchedQuery = query
            searchError = DataError.message(for: error)
            phase = .failed
        }
    }

    /// Starts everything picked, with one undo; whatever doesn't save stays picked and is named. True once all of it has.
    public func save() async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        saveError = nil
        picked = await library.startWatching(picked)
        guard !picked.isEmpty else { return true }
        let names = picked.map(\.name).formatted(.list(type: .and))
        saveError = String(localized: "Couldn't add \(names). Try again.", bundle: .module)
        return false
    }
}
