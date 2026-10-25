import SwiftUI

/// Low-emphasis text button for secondary navigation such as "Back".
public struct SecondaryTextButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    public init(title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

#Preview {
    SecondaryTextButton(title: "Back") {}
}
