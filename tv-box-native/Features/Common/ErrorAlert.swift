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

    /// Says why a follow, unfollow, or its undo didn't save; the tabs share one, and a sheet over them has its own.
    func followSaveErrorAlert(_ members: MembersModel, isCovered: Bool = false) -> some View {
        errorAlert(message: isCovered ? nil : members.saveError, dismiss: members.dismissSaveError)
    }
}
