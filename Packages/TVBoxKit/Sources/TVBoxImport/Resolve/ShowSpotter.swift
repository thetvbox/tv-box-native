import Foundation
import TVBoxData

/// Names the show in a picture for the camera in Search, without bringing anything into the diary.
public nonisolated struct ShowSpotter: Sendable {
    private let posters: PosterFinder
    private let reading: ImportReading

    public init(tmdb: any TmdbService, reading: ImportReading) {
        posters = PosterFinder(matcher: ShowMatcher(tmdb: tmdb), vision: reading.vision)
        self.reading = reading
    }

    /// A quick look while the camera moves: only a poster that looks the same as TMDB's counts, so it never guesses.
    func glance(at picture: Data) async -> ShowRef? {
        let phrases = PosterFinder.phrases(in: await reading.vision.text(inImage: picture).words)
        let shows = await posters.candidates(for: Array(phrases.prefix(ImportConstants.Poster.glancePhrases)))
        return await posters.recognized(in: picture, among: shows)?.match.show
    }

    /// A careful look at one picture: the show it most likely is, then others whose names are in it.
    func look(at data: Data) async -> [ShowRef] {
        let picture = Picture(data: data, text: await reading.vision.text(inImage: data))
        let seen = await reading.interpreter?.look(at: data, words: picture.text.largestFirst)?.titles ?? []
        let phrases = seen + PosterFinder.phrases(in: picture.text.words)
        let best = await posters.find(in: picture, named: seen)?.match.show
        let named = await posters.candidates(for: Array(phrases.prefix(ImportConstants.Poster.searches))).filter { show in
            phrases.contains { TitleKey($0).isLike(TitleKey(show.name)) }
        }
        var found = best.map { [$0] } ?? []
        for show in named.map(\.ref) where !found.contains(where: { $0.id == show.id }) { found.append(show) }
        return Array(found.prefix(ImportConstants.Poster.others))
    }
}
