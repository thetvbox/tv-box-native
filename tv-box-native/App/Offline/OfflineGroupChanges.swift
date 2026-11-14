import Foundation
import TVBoxCore
import TVBoxData

/// Group changes for UI tests: none, unless the launch asks for Grace to rate Andor, unwatched, soon after Activity starts listening.
nonisolated final class OfflineGroupChangesBackend: GroupChangesBackend {
    private let ratings: OfflineShowRowBackend<ShowRating>
    private let arrives: Bool

    init(ratings: OfflineShowRowBackend<ShowRating>, arrives: Bool) {
        self.ratings = ratings
        self.arrives = arrives
    }

    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        guard arrives else { return stream }
        let arrival = Task { [ratings] in
            try? await Task.sleep(for: OfflineConstants.Live.arrivalDelay)
            guard !Task.isCancelled, let rating = Self.gracesRating() else { return }
            _ = try? await ratings.upsert(rating)
            continuation.yield()
        }
        continuation.onTermination = { _ in arrival.cancel() }
        return stream
    }

    private static func gracesRating() -> ShowRating? {
        OfflineRows.decode(ShowRating.self, OfflineRows.showRow(
            OfflineConstants.People.grace, show: OfflineConstants.Watching.andor, name: "Andor",
            extra: ["rating": OfflineConstants.Live.rating, "rated_at": OfflineRows.timestamp(.now)]
        ))
    }
}
