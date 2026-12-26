import SwiftUI
import TVBoxCore

extension View {
    /// The system alert that names a new list, wherever one can be started.
    func newListAlert(isPresented: Binding<Bool>, create: @escaping (String) async -> Void) -> some View {
        modifier(NewListAlert(isPresented: isPresented, create: create))
    }
}

private struct NewListAlert: ViewModifier {
    @Binding var isPresented: Bool
    let create: (String) async -> Void
    @State private var name = ""

    func body(content: Content) -> some View {
        content
            .alert("New List", isPresented: $isPresented) {
                TextField("Name", text: $name)
                Button("Cancel", role: .cancel) { name = "" }
                Button("Create") {
                    let picked = name
                    name = ""
                    Task { await create(picked) }
                }
                .disabled(name.trimmed.isEmpty)
            } message: {
                Text("Give the list a name, such as Comfort Shows.")
            }
    }
}
