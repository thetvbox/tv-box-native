import Foundation
import Observation
import TVBoxData

/// What the camera sees right now, as a picture to read; nil until it has seen something.
public nonisolated protocol CameraFeed: Sendable {
    func frame() async -> Data?
}

/// Search's camera: it recognizes a poster by itself as the camera moves, and looks harder at a picture taken or picked.
@MainActor
@Observable
public final class ShowCameraModel {
    public typealias Sleeper = @Sendable (Duration) async throws -> Void

    public enum Phase: Equatable {
        case looking
        /// Working on a picture that was taken or picked.
        case reading(Data)
        /// The show it is, then others it could be, and the picture they were found in.
        case found([ShowRef], Data)
        case nothing(Data)
    }

    public private(set) var phase: Phase = .looking
    @ObservationIgnored private let spotter: ShowSpotter
    @ObservationIgnored private let sleep: Sleeper
    /// Shows the member said it wasn't, so the camera doesn't stop at the same one again.
    @ObservationIgnored private var rejected: Set<Int> = []

    public init(spotter: ShowSpotter, sleep: @escaping Sleeper = { try await Task.sleep(for: $0) }) {
        self.spotter = spotter
        self.sleep = sleep
    }

    /// Glances at what the camera sees every moment until it knows the show; runs until the page closes.
    public func watch(_ feed: any CameraFeed) async {
        while !Task.isCancelled {
            do { try await sleep(.milliseconds(ShowCameraConstants.glancePauseMilliseconds)) } catch { return }
            guard phase == .looking, let picture = await feed.frame(), let show = await spotter.glance(at: picture) else { continue }
            // The shutter may have been pressed while this glance was being worked out.
            guard phase == .looking, !rejected.contains(show.id) else { continue }
            phase = .found([show], picture)
        }
    }

    /// Takes what the camera sees now and looks at it properly.
    public func capture(_ feed: any CameraFeed) async {
        guard phase == .looking, let picture = await feed.frame() else { return }
        await read(picture)
    }

    /// Looks at a picture taken or picked from Photos.
    public func read(_ picture: Data) async {
        phase = .reading(picture)
        let shows = await spotter.look(at: picture).filter { !rejected.contains($0.id) }
        guard phase == .reading(picture) else { return }
        phase = shows.isEmpty ? .nothing(picture) : .found(shows, picture)
    }

    /// Goes back to the camera, remembering that none of the shows offered was the one.
    public func lookAgain() {
        if case let .found(shows, _) = phase { rejected.formUnion(shows.map(\.id)) }
        phase = .looking
    }

    /// The picture being read or already read, held still over the camera.
    public var picture: Data? {
        switch phase {
        case .looking: nil
        case let .reading(picture), let .found(_, picture), let .nothing(picture): picture
        }
    }
}

nonisolated enum ShowCameraConstants {
    /// Often enough to feel instant, and seldom enough to leave the phone cool.
    static let glancePauseMilliseconds = 600
}
