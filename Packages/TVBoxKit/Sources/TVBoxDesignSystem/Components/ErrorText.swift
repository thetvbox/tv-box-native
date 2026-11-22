import SwiftUI

/// An inline error message, announced to VoiceOver when it appears; centered under a form, or leading in a form footer.
public struct ErrorText: View {
    private let message: String
    private let alignment: TextAlignment

    public init(message: String, alignment: TextAlignment = .center) {
        self.message = message
        self.alignment = alignment
    }

    public var body: some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(Palette.error)
            .multilineTextAlignment(alignment)
            .onChange(of: message, initial: true) { AccessibilityNotification.Announcement(message).post() }
    }
}

#Preview {
    ErrorText(message: "Something went wrong.")
}
