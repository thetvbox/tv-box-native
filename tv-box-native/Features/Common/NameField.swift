import SwiftUI
import UIKit

/// A field for part of someone's name, cut off at what the database keeps.
struct NameField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    let contentType: UITextContentType
    let limit: Int

    var body: some View {
        TextField(title, text: Binding(get: { text }, set: { text = String($0.prefix(limit)) }))
            .textContentType(contentType)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
    }
}

#Preview {
    @Previewable @State var name = "Ada"
    Form { NameField(title: "First Name", text: $name, contentType: .givenName, limit: 50) }
}
