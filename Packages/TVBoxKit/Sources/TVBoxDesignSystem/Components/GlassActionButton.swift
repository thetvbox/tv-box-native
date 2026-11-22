import SwiftUI

/// Full-width Liquid Glass button used for every primary and secondary action.
public struct GlassActionButton: View {
    public enum Style {
        case prominent
        case regular
    }

    private let title: LocalizedStringKey
    private let systemImage: String?
    private let style: Style
    private let isBusy: Bool
    private let action: () -> Void

    /// `isBusy` swaps the title for a spinner and stops further taps while the action runs.
    public init(
        title: LocalizedStringKey,
        systemImage: String? = nil,
        style: Style = .regular,
        isBusy: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.isBusy = isBusy
        self.action = action
    }

    public var body: some View {
        Group {
            switch style {
            case .prominent:
                Button(action: action) { label }.buttonStyle(.glassProminent).tint(Palette.prominentFill)
            case .regular:
                // The audit compares the button's fill with the page behind it, so a pale or clear fill fails even with dark text.
                Button(action: action) { label.foregroundStyle(Palette.secondaryFillLabel) }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.secondaryFill)
            }
        }
        .disabled(isBusy)
        .accessibilityLabel(Text(title))
        .accessibilityValue(isBusy ? Text("In progress", bundle: .module) : Text(verbatim: ""))
    }

    private var label: some View {
        Group {
            if isBusy {
                ProgressView()
            } else if let systemImage {
                Label(title, systemImage: systemImage)
            } else {
                Text(title)
            }
        }
        // Semibold like system buttons; thin glyph strokes anti-alias to grey and fail the contrast audit.
        .fontWeight(.semibold)
        .frame(maxWidth: .infinity)
        .frame(minHeight: Metrics.controlHeight)
    }
}

#Preview {
    VStack {
        GlassActionButton(title: "Continue", style: .prominent) {}
        GlassActionButton(title: "Sign in with Passkey", systemImage: AppSymbols.passkey) {}
        GlassActionButton(title: "Sign in with Passkey", isBusy: true) {}
    }
    .padding()
}
