import Foundation
import Observation
import TVBoxData

/// Bringing in history from anywhere: read what was brought, find its shows on TMDB as they appear, review, then save it.
@MainActor
@Observable
public final class ImportModel {
    public enum Phase: Equatable {
        case choosing
        /// Reading and finding shows; the ones found so far, newest last.
        case reading(found: [ShowRef])
        case reviewing(ImportReview)
        case importing(ImportReview)
        case finished(ImportOutcome)
        case unreadable(ImportError)
        case failedToSave(ImportReview, message: String)
    }

    public internal(set) var phase: Phase = .choosing
    /// The photos and screenshots being read, to show while they are.
    public private(set) var pictures: [Data] = []
    /// Why a show's seasons couldn't be loaded, until it's dismissed.
    public internal(set) var problem: String?
    /// Whether Apple Intelligence is helping read, so the reading screen can say so.
    public let isIntelligent: Bool
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let documents: DocumentReader
    @ObservationIgnored private let claimReader: ClaimReader
    @ObservationIgnored private let pictureReader: PictureReader
    @ObservationIgnored let resolver: ClaimResolver
    /// Every aired episode of the shows whose seasons are being chosen, by show and season.
    @ObservationIgnored var everyEpisode: [Int: [Int: [ImportedEpisode]]] = [:]
    @ObservationIgnored private let library: ImportLibrary

    public init(
        userID: UUID,
        tmdb: any TmdbService,
        library: ImportLibrary,
        reading: ImportReading
    ) {
        self.userID = userID
        documents = DocumentReader(vision: reading.vision)
        claimReader = ClaimReader(interpreter: reading.interpreter)
        isIntelligent = reading.interpreter != nil
        let matcher = ShowMatcher(tmdb: tmdb)
        pictureReader = PictureReader(claimReader: claimReader, posters: PosterFinder(matcher: matcher, vision: reading.vision))
        resolver = ClaimResolver(matcher: matcher, speller: EpisodeSpeller(tmdb: tmdb, now: reading.now))
        self.library = library
    }

    /// Reads everything brought at once, such as several screenshots, and ends on the review, or on why nothing came of it.
    public func read(_ inputs: [ImportInput]) async {
        pictures = inputs.compactMap(\.picture)
        phase = .reading(found: [])
        var gathered = Gathered()
        for input in inputs { await gather(await documents.read(input), into: &gathered) }
        let resolved = await resolver.resolve(claims: gathered.claims, known: gathered.history) { [weak self] show in
            await self?.found(show)
        }
        let review = ImportReview(
            source: gathered.source, shows: ClaimResolver.merged(gathered.pictured + resolved.shows), missing: resolved.missing,
            leftOut: gathered.leftOut
        )
        phase = review.isEmpty ? .unreadable(gathered.readAnything ? .noEpisodes : .unrecognizedFile) : .reviewing(review)
    }

    /// Adds what one document holds: a tracker's history, the show a picture is of, or what it says was watched.
    private func gather(_ document: ImportDocument, into gathered: inout Gathered) async {
        gathered.readAnything = gathered.readAnything || !document.isEmpty
        switch document {
        case let .history(history):
            gathered.known += history.shows.flatMap(\.episodes)
            gathered.sources.insert(history.source)
            return
        case let .picture(picture):
            switch await pictureReader.read(picture) {
            case let .show(pictured):
                found(pictured.match.show)
                gathered.pictured.append(await reviewed(pictured))
            case let .claims(claims):
                gathered.claims += claims
            }
        case .table, .text:
            let reading = await claimReader.read(document)
            gathered.claims += reading.claims
            gathered.leftOut += reading.leftOut
        }
        gathered.sources.insert(.document)
    }

    /// A show recognized from its poster, with nothing marked watched until the member says so.
    private func reviewed(_ pictured: PicturedShow) async -> ReviewedShow {
        let named = [WatchClaim(title: pictured.match.show.name, span: .unspecified)]
        var show = await resolver.review(named, as: pictured.match)
        show.isPictured = true
        show.picturedSeason = pictured.season
        return show
    }

    /// Saves the reviewed episodes, undated ones as the member chose, and the shows for later, then has the library read itself again.
    public func save(undated: UndatedChoice = .dateUnknown) async {
        guard case let .reviewing(review) = phase else { return }
        phase = .importing(review)
        do {
            let rows = review.rows(userID: userID, undated: undated)
            let added = rows.isEmpty ? 0 : try await library.watched.importEpisodes(rows)
            for show in review.forLater { try await library.saveForLater(show.show) }
            phase = .finished(ImportOutcome(added: added, shows: review.shows.map(\.show), saved: review.forLater.map(\.show)))
        } catch {
            phase = .failedToSave(review, message: DataError.message(for: error))
            return
        }
        // The member sees it's done straight away; the library reads itself again behind the finish screen.
        await library.refresh()
    }

    /// What's about to come in, while it's reviewed, while it saves, and after it failed to save.
    public var review: ImportReview? {
        switch phase {
        case let .reviewing(review), let .importing(review), let .failedToSave(review, _): review
        default: nil
        }
    }

    /// Why the last save failed, until it's dismissed.
    public var saveError: String? {
        if case let .failedToSave(_, message) = phase { message } else { nil }
    }

    /// Back to the review after a failed save, ready to try again.
    public func dismissSaveError() {
        guard case let .failedToSave(review, _) = phase else { return }
        phase = .reviewing(review)
    }

    /// Goes back to choosing what to import.
    public func startOver() {
        pictures = []
        phase = .choosing
    }

    private func found(_ show: ShowRef) {
        guard case let .reading(found) = phase, !found.contains(where: { $0.id == show.id }) else { return }
        phase = .reading(found: found + [show])
    }
}

/// What everything brought at once came to, before its shows are looked up.
private nonisolated struct Gathered {
    var known: [ImportedEpisode] = []
    var claims: [WatchClaim] = []
    var pictured: [ReviewedShow] = []
    var sources: Set<HistorySource> = []
    var leftOut = 0
    var readAnything = false

    var history: ImportedHistory? {
        known.isEmpty ? nil : ImportedHistory(source: .document, watches: known)
    }

    /// The tracker when everything came from one.
    var source: HistorySource {
        sources.count == 1 ? sources.first ?? .document : .document
    }
}

/// What an import added: episodes new to the diary, their shows, and shows saved to the watchlist.
public nonisolated struct ImportOutcome: Equatable, Sendable {
    public let added: Int
    public let shows: [ShowRef]
    public let saved: [ShowRef]

    public init(added: Int, shows: [ShowRef], saved: [ShowRef] = []) {
        self.added = added
        self.shows = shows
        self.saved = saved
    }
}

/// Where an import goes: the member's diary, their watchlist, and the pages that show both once it's in.
public struct ImportLibrary {
    let watched: any WatchedBackend
    let saveForLater: @MainActor (ShowRef) async throws -> Void
    let refresh: @MainActor () async -> Void

    public init(
        watched: any WatchedBackend,
        saveForLater: @escaping @MainActor (ShowRef) async throws -> Void,
        refresh: @escaping @MainActor () async -> Void
    ) {
        self.watched = watched
        self.saveForLater = saveForLater
        self.refresh = refresh
    }
}

/// How the import reads: the app's eyes for pictures and PDFs, and Apple Intelligence where the device has it.
public nonisolated struct ImportReading: Sendable {
    let vision: any DocumentVision
    let interpreter: (any HistoryInterpreter)?
    let now: @Sendable () -> Date

    public init(vision: any DocumentVision, interpreter: (any HistoryInterpreter)?, now: @escaping @Sendable () -> Date = { .now }) {
        self.vision = vision
        self.interpreter = interpreter
        self.now = now
    }
}

extension ImportDocument {
    /// True when nothing at all could be read, such as a blank screenshot.
    nonisolated var isEmpty: Bool {
        switch self {
        case .history: false
        case let .table(rows): rows.allSatisfy { $0.allSatisfy(\.isEmpty) }
        case let .text(text): text.allSatisfy(\.isWhitespace)
        case let .picture(picture): picture.text.words.isEmpty && picture.text.lines.isEmpty
        }
    }
}

extension ImportInput {
    /// The picture itself, for one brought as a photo, a screenshot, or an image file.
    nonisolated var picture: Data? {
        switch self {
        case let .image(data): data
        case let .file(_, data): FileSignature.isImage(data) ? data : nil
        case .text: nil
        }
    }
}
