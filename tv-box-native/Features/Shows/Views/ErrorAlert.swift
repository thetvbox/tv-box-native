import SwiftUI
import TVBoxSocial

extension View {
    /// Says why something didn't save, with the system alert; dismissing it clears the error.
    func errorAlert(_ title: LocalizedStringKey = "Couldn't Save", message: String?, dismiss: @escaping () -> Void) -> some View {
        let shown = Binding(get: { message != nil }, set: { shown in if !shown { dismiss() } })
        return alert(title, isPresented: shown, presenting: message) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }

    /// Says why a follow, unfollow, or its undo didn't save; one per screen that presents, so it never shows twice.
    func followSaveErrorAlert(_ members: MembersModel) -> some View {
        errorAlert(message: members.saveError, dismiss: members.dismissSaveError)
    }
}
