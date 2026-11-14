import SwiftUI
import TVBoxSocial

extension View {
    /// Says why a follow, unfollow, or its undo didn't save; one per screen that presents, so it never shows twice.
    func followSaveErrorAlert(_ members: MembersModel) -> some View {
        alert(
            "Couldn't Save",
            isPresented: Binding(get: { members.saveError != nil }, set: { shown in if !shown { members.dismissSaveError() } }),
            presenting: members.saveError
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }
}
