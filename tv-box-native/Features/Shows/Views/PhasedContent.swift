import SwiftUI
import TVBoxData

/// A screen's content by load phase: what loaded, why it failed with Try Again, or a placeholder meanwhile.
struct PhasedContent<Loaded: View, Failure: View, Placeholder: View>: View {
    let phase: LoadPhase
    let failure: Failure
    @ViewBuilder let loaded: () -> Loaded
    @ViewBuilder let placeholder: () -> Placeholder

    var body: some View {
        switch phase {
        case .loaded: loaded()
        case .failed: failure
        default: placeholder()
        }
    }
}

extension PhasedContent where Placeholder == LoadingIndicator {
    init(phase: LoadPhase, failure: Failure, @ViewBuilder loaded: @escaping () -> Loaded) {
        self.init(phase: phase, failure: failure, loaded: loaded, placeholder: LoadingIndicator.init)
    }
}

/// The large system spinner a screen shows while its first read runs.
struct LoadingIndicator: View {
    var body: some View {
        ProgressView()
            .controlSize(.large)
    }
}

#Preview {
    PhasedContent(phase: .loading, failure: LoadFailureView(title: "Couldn't Load", message: nil, retryID: "") {}) {
        Text(verbatim: "Loaded")
    }
}
