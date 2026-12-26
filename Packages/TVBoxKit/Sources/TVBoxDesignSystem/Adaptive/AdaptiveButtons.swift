import SwiftUI

#if os(iOS)
/// A sheet's close button: iOS 26's round close button, or iOS 18's grey circled cross.
public struct CloseButton: View {
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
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

/// A toolbar button with a count: iOS 26's own badge, or on iOS 18, whose toolbars ignore badges, a red count on its icon.
public struct BadgedToolbarButton: View {
    private let title: LocalizedStringKey
    private let systemImage: String
    private let number: Int
    private let action: () -> Void

    public init(_ title: LocalizedStringKey, systemImage: String, count: Int, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.number = count
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
            Button(title, systemImage: systemImage, action: action)
                .badge(number)
        } else {
            Button(action: action) {
                Image(systemName: systemImage)
                    .overlay(alignment: .topTrailing) { countBadge }
            }
            .accessibilityLabel(Text(title))
            .accessibilityValue(number > 0 ? Text(number, format: .number) : Text(verbatim: ""))
        }
    }

    @ViewBuilder private var countBadge: some View {
        if number > 0 {
            Text(number, format: .number)
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, Metrics.badgePadding)
                .frame(minWidth: Metrics.badgeSize, minHeight: Metrics.badgeSize)
                .background(.red, in: .capsule)
                .offset(x: Metrics.badgeOffset, y: -Metrics.badgeOffset)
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
        if #available(iOS 26, *) {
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

/// A sheet's cancel button: iOS 26's own, or iOS 18's Cancel in words.
public struct CancelButton: View {
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
            Button(role: .cancel, action: action)
        } else {
            Button(role: .cancel, action: action) { Text("Cancel", bundle: .module) }
        }
    }
}

/// Rarely used actions: iOS 27's own overflow menu in the bar, or iOS 18's More menu in the top corner.
public struct AdaptiveOverflowMenu<Content: View>: ToolbarContent {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some ToolbarContent {
        if #available(iOS 27, *) {
            ToolbarOverflowMenu { content }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    content
                } label: {
                    Label { Text("More", bundle: .module) } icon: { Image(systemName: AppSymbols.more) }
                }
            }
        }
    }
}

/// A gap between two trailing bar buttons so each gets its own glass, iOS 26 on; iOS 18 spaces them itself.
public struct AdaptiveToolbarSpacer: ToolbarContent {
    public init() {}

    public var body: some ToolbarContent {
        if #available(iOS 26, *) {
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
    }
}

#Preview {
    NavigationStack {
        Text(verbatim: "Sheet")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton {} }
                ToolbarItem(placement: .confirmationAction) { ConfirmButton {} }
                ToolbarItem(placement: .topBarLeading) { CancelButton {} }
                ToolbarItem(placement: .topBarTrailing) { BadgedToolbarButton("Notifications", systemImage: "bell", count: 3) {} }
                AdaptiveOverflowMenu { Button("Delete", role: .destructive) {} }
            }
    }
}
#endif
