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
            .foregroundStyle(Palette.secondaryText)
            .frame(minHeight: Metrics.minimumTapTarget)
            .contentShape(Rectangle())
    }
}

#Preview {
    SecondaryTextButton(title: "Back") {}
}
