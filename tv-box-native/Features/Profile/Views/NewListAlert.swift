import SwiftUI
import TVBoxProfile

extension View {
    /// The system alert that names a new list and creates it, from the profile's shelf or the Lists page.
    func newListAlert(isPresented: Binding<Bool>, model: ProfileModel) -> some View {
        modifier(NewListAlert(isPresented: isPresented, model: model))
    }
}

private struct NewListAlert: ViewModifier {
    @Binding var isPresented: Bool
    let model: ProfileModel
    @State private var name = ""

    func body(content: Content) -> some View {
        content
            .alert("New List", isPresented: $isPresented) {
                TextField("Name", text: $name)
                Button("Cancel", role: .cancel) { name = "" }
                Button("Create") { create() }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } message: {
                Text("Give the list a name, such as Comfort Shows.")
            }
    }

    private func create() {
        let picked = name
        name = ""
        Task { _ = await model.createList(named: picked) }
    }
}
