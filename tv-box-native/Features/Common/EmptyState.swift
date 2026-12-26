import SwiftUI
import TVBoxDesignSystem

/// The system's empty state for a page with nothing on it yet, its reason in the app's own grey so it reads over glass.
struct EmptyState: View {
    let title: LocalizedStringKey
    let systemImage: String
    let description: Text

    init(_ title: LocalizedStringKey, systemImage: String, description: Text) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        ContentUnavailableView(title, systemImage: systemImage, description: description.foregroundStyle(Palette.secondaryText))
    }
}

#Preview {
    EmptyState("No Lists Yet", systemImage: "list.bullet.rectangle", description: Text("Make a list to group shows your way."))
}
