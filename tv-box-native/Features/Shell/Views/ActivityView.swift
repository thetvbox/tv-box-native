import SwiftUI

/// The Activity tab; the group feed arrives in Phase 6.
struct ActivityView: View {
    var body: some View {
        NavigationStack {
            ComingSoonView(message: "See what the people you follow finished, rated, and are watching now.")
                .navigationTitle("Activity")
                .accessibilityIdentifier(AccessibilityID.Activity.screen)
        }
    }
}

#Preview {
    ActivityView()
}
