import SwiftUI
import TVBoxDesignSystem

/// A setup page's one button, with what went wrong above it so it's seen wherever the page is scrolled.
struct FormAction: View {
    let title: LocalizedStringKey
    let error: String?
    let isBusy: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            if let error {
                problem(error)
            }
            GlassActionButton(title: title, style: .prominent, isBusy: isBusy, action: action)
                .accessibilityIdentifier(AccessibilityID.Form.submit)
        }
        .frame(maxWidth: Metrics.formMaxWidth)
        .padding(.horizontal, Metrics.spacingLarge)
        .padding(.vertical, Metrics.spacingSmall)
        .motionSensitiveAnimation(value: error)
        .sensoryFeedback(.error, trigger: error) { _, new in new != nil }
    }

    /// On glass while the page scrolls beneath it, and plain at the largest text sizes, where the button is part of the page.
    @ViewBuilder
    private func problem(_ error: String) -> some View {
        let text = ErrorText(message: error)
            .accessibilityIdentifier(AccessibilityID.Form.error)
        if typeSize.isAccessibilitySize {
            text
        } else {
            text
                .padding(.horizontal, Metrics.spacingMedium)
                .padding(.vertical, Metrics.spacingXSmall)
                .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
        }
    }
}

#Preview {
    FormAction(title: "Create Account", error: "Pick your birthday, so we can confirm you're old enough for TV Box.", isBusy: false) {}
}
