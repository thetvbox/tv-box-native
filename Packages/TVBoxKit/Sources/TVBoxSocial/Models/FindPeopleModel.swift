import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// Finding people by username or name; nobody is listed until something is typed.
@MainActor
@Observable
public final class FindPeopleModel {
    public private(set) var results: [Member] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    @ObservationIgnored private let backend: any MembersBackend
    @ObservationIgnored private let pause: Duration

    public init(backend: any MembersBackend, pause: Duration = SocialConstants.searchPause) {
        self.backend = backend
        self.pause = pause
    }

    /// What's typed without the @ people write before a username, once there's enough of it to search for.
    public static func searchable(_ typed: String) -> String? {
        let name = typed.trimmed.drop { $0 == "@" }
        return name.count >= SocialConstants.shortestSearch ? String(name) : nil
    }

    /// Searches once typing rests; the task calling this is cancelled by the next letter, so only the latest search lands.
    public func search(_ typed: String) async {
        guard let query = Self.searchable(typed) else {
            results = []
            errorMessage = nil
            phase = .idle
            return
        }
        do {
            try await Task.sleep(for: pause)
            phase = .loading
            errorMessage = nil
            let found = try await backend.find(query)
            try Task.checkCancellation()
            results = found
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }
}
