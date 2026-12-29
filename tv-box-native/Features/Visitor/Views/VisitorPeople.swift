import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// What an @name in Search answers before there's an account, since only members can look each other up.
struct VisitorPeople: View {
    let gate: AccountGate

    var body: some View {
        ContentUnavailableView {
            Label("Find a Friend", systemImage: PeopleViewConstants.Symbol.find)
        } description: {
            Text("Sign in to look up people you know by username.")
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Sign In") { gate.ask() }
                .prominentActionStyle()
                .accessibilityIdentifier(AccessibilityID.Visitor.signIn)
        }
        .padding(.top, Metrics.spacingMedium)
    }
}

#Preview {
    VisitorPeople(gate: AccountGate())
}
