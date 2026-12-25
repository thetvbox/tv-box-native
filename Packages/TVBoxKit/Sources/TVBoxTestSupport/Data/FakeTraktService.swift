import Synchronization
import TVBoxData

public final class FakeTraktService: TraktService, Sendable {
    private let known: Mutex<ExternalRatings?>
    private let readCount = Mutex(0)

    public init(scores: ExternalRatings? = nil) {
        known = Mutex(scores)
    }

    public var reads: Int { readCount.withLock(\.self) }

    public func answer(_ scores: ExternalRatings?) {
        known.withLock { $0 = scores }
    }

    public func scores(imdbID: String?) async -> ExternalRatings? {
        readCount.withLock { $0 += 1 }
        return known.withLock(\.self)
    }
}
