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
    private let action: () -> Void

    public init(title: LocalizedStringKey, systemImage: String? = nil, style: Style = .regular, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.action = action
    }

    public var body: some View {
        switch style {
        case .prominent:
            Button(action: action) { label }.buttonStyle(.glassProminent).tint(Palette.prominentFill)
        case .regular:
            // Primary text keeps its contrast on glass over any background; an accent label fails the audit.
            Button(action: action) { label.foregroundStyle(.primary) }.buttonStyle(.glass)
        }
    }

    private var label: some View {
        Group {
            if let systemImage {
                Label(title, systemImage: systemImage)
            } else {
                Text(title)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: Metrics.controlHeight)
    }
}

#Preview {
    VStack {
        GlassActionButton(title: "Continue", style: .prominent) {}
        GlassActionButton(title: "Sign in with Passkey", systemImage: AppSymbols.passkey) {}
    }
    .padding()
}
