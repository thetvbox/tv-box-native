// The Simulator has no Visual Intelligence, so this builds only for devices.
#if canImport(VisualIntelligence)
import AppIntents
import CoreImage
import TVBoxData
import TVBoxIntents
import Vision
import VisualIntelligence

/// Visual Intelligence's search from the camera or a screenshot: the shows whose titles appear in what's pictured, such as a poster.
@available(iOS 26, *)
struct ShowVisualSearch: IntentValueQuery {
    func values(for input: SemanticContentDescriptor) async throws -> [ShowEntity] {
        let tmdb = try await AppVisualSearch.tmdb()
        var phrases = input.labels
        if let pixels = input.pixelBuffer {
            let image = pixels.withUnsafeBuffer { CIImage(cvPixelBuffer: $0) }
            phrases = await AppVisualSearch.titles(in: image) + phrases
        }
        let asked = Array(phrases.prefix(AppVisualSearch.searchesPerLook))
        let answers = await boundedResults(for: asked) { phrase in await Swift.Result { try await tmdb.searchShows(query: phrase) } }
        let shows = asked.compactMap { try? answers[$0]?.get() }.flatMap { $0.prefix(AppVisualSearch.resultsPerSearch) }
        // With no answer at all, the reason says more than finding nothing would.
        if shows.isEmpty, let answer = answers.values.first { _ = try answer.get() }
        var seen = Set<Int>()
        return shows.filter { seen.insert($0.id).inserted }.map { ShowEntity($0.ref) }
    }
}

/// What the visual search reads from a picture and asks TMDB.
@MainActor
enum AppVisualSearch {
    nonisolated static let searchesPerLook = 4
    nonisolated static let resultsPerSearch = 3
    nonisolated static let shortestTitle = 2
    nonisolated static let longestTitle = 60

    /// TMDB through the running app, which registers itself as it launches.
    static func tmdb() throws -> any TmdbService {
        guard let app = try WatchNextRegistry.service() as? AppWatchNext else { throw WatchNextError.signedOut }
        return app.tmdb
    }

    /// The largest lines of text in the picture first, since a title is usually the biggest words on a poster.
    nonisolated static func titles(in image: CIImage) async -> [String] {
        guard let lines = try? await RecognizeTextRequest().perform(on: image) else { return [] }
        return lines
            .sorted { $0.boundingBox.height > $1.boundingBox.height }
            .compactMap { $0.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { (shortestTitle...longestTitle).contains($0.count) }
    }
}
#endif
