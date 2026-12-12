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
        // The tap target lives in the label, since a plain button on iOS 18 answers only to its label, not to frames added around it.
        Button(action: action) {
            Text(title)
                .font(.footnote)
                .padding(.horizontal, Metrics.spacingSmall)
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.secondaryText)
    }
}

#Preview {
    SecondaryTextButton(title: "Back") {}
}
