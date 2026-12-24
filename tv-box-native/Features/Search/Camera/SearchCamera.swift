import Observation
import SwiftUI
import TVBoxImport

/// The camera as its page sees it: whether it's running, its light, and what it shows; UI tests get a still picture instead.
@MainActor
@Observable
final class SearchCamera {
    enum State {
        case starting, ready
        /// The member said no to the camera.
        case denied
        case missing
    }

    private(set) var state: State = .starting
    private(set) var hasLight = false
    private(set) var isLit = false
    @ObservationIgnored private let live: LiveCamera?
    @ObservationIgnored private let still: StillPicture?

    init(still: StillPicture? = .forUITests) {
        self.still = still
        live = still == nil && LiveCamera.isAvailable ? LiveCamera() : nil
    }

    var feed: any CameraFeed { live ?? still ?? StillPicture(data: nil) }

    @ViewBuilder var preview: some View {
        if let live {
            CameraPreview(source: live.source)
        } else if let picture = still?.data {
            BroughtPicture(data: picture)
        }
    }

    func start() async {
        guard let live else {
            state = still == nil ? .missing : .ready
            return
        }
        state = await live.start() ? .ready : .denied
        hasLight = await live.hasLight
    }

    func stop() {
        guard let live else { return }
        Task { await live.stop() }
    }

    func toggleLight() {
        isLit.toggle()
        let isLit = isLit
        guard let live else { return }
        Task { await live.setLight(isLit) }
    }
}

/// One picture that never changes, standing in for the camera where there is none.
nonisolated struct StillPicture: CameraFeed {
    let data: Data?

    func frame() async -> Data? { data }

    /// The bundled picture a UI test names, such as `-uitest-camera OfflineImportPoster.png`.
    static var forUITests: StillPicture? {
        guard let name = UserDefaults.standard.string(forKey: OfflineConstants.cameraKey) else { return nil }
        return StillPicture(data: Bundle.main.url(forResource: name, withExtension: nil).flatMap { try? Data(contentsOf: $0) })
    }
}
