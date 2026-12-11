import SwiftUI

#if os(iOS)
/// A sheet's close button: iOS 26's round close button, or iOS 18's grey circled cross.
public struct CloseButton: View {
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, macOS 26, *) {
            Button(role: .close, action: action)
        } else {
            Button(action: action) {
                Image(systemName: AppSymbols.close)
                    .font(.title3)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Palette.secondaryText)
            }
            .accessibilityLabel(Text("Close", bundle: .module))
        }
    }
}

/// A sheet's confirm button: iOS 26's checkmark or titled confirm button, or iOS 18's bold text button.
public struct ConfirmButton: View {
    private let title: Text?
    private let action: () -> Void

    /// Without a title it reads Done, or shows iOS 26's checkmark.
    public init(_ title: Text? = nil, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, macOS 26, *) {
            if let title {
                Button(role: .confirm, action: action) { title }
            } else {
                Button(role: .confirm, action: action)
            }
        } else {
            Button(action: action) {
                (title ?? Text("Done", bundle: .module)).fontWeight(.semibold)
            }
        }
    }
}

#Preview {
    NavigationStack {
        Text(verbatim: "Sheet")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton {} }
                ToolbarItem(placement: .confirmationAction) { ConfirmButton {} }
            }
    }
}
#endif
