import SwiftUI
import TVBoxCore

/// Opens the one page for bringing a friend in, wherever the app offers to.
struct InviteButton<Label: View>: View {
    let user: AppUser
    @ViewBuilder let label: Label
    @State private var isInviting = false

    var body: some View {
        Button { isInviting = true } label: { label }
            .accessibilityIdentifier(AccessibilityID.Members.invite)
            .sheet(isPresented: $isInviting) { InviteView(user: user) }
    }
}

#Preview {
    InviteButton(user: PreviewSamples.user) {
        Label("Invite Friends", systemImage: PeopleViewConstants.Symbol.invite)
    }
}
