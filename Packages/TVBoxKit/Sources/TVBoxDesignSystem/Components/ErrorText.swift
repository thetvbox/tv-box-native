import SwiftUI

/// Inline, centered error message shown beneath a form.
public struct ErrorText: View {
    private let message: String

    public init(message: String) {
        self.message = message
    }

    public var body: some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(Palette.error)
            .multilineTextAlignment(.center)
            .onAppear { AccessibilityNotification.Announcement(message).post() }
    }
}

#Preview {
    ErrorText(message: "Something went wrong.")
}
