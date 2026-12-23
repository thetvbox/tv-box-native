import SwiftUI

/// How far a page's content sits from each side: the system's own margins, which its titles, search fields, and lists keep.
public struct PageMargin: Equatable, Sendable {
    public let leading: CGFloat
    /// Smaller than the leading one where the system's bars stand beside the page, as on iPhone Duo.
    public let trailing: CGFloat

    /// What's left of a width between the two.
    public func room(in width: CGFloat) -> CGFloat {
        width - leading - trailing
    }
}

public extension EnvironmentValues {
    @Entry var pageMargin = PageMargin(leading: Metrics.spacingMedium, trailing: Metrics.spacingMedium)
}

/// Hands the system's margins for this window, wider on the bigger iPhones, to everything inside.
private struct PageMarginReader: ViewModifier {
    @State private var margin = EnvironmentValues().pageMargin

    func body(content: Content) -> some View {
        content
            .environment(\.pageMargin, margin)
            #if canImport(UIKit)
            .background { SystemMarginReader(margin: $margin).ignoresSafeArea().accessibilityHidden(true) }
            #endif
    }
}

#if canImport(UIKit)
/// An empty view as big as the page: only UIKit says which margins the system keeps for its bars and lists.
private struct SystemMarginReader: UIViewControllerRepresentable {
    @Binding var margin: PageMargin

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.onChange = { margin = $0 }
    }

    final class Controller: UIViewController {
        var onChange: ((PageMargin) -> Void)?
        private var reported: PageMargin?

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            report()
        }

        override func viewLayoutMarginsDidChange() {
            super.viewLayoutMarginsDidChange()
            report()
        }

        /// Waits for a window, since the system doesn't know the margins before the page has one, and leaves the pass that measured it.
        private func report() {
            let margin = PageMargin(leading: systemMinimumLayoutMargins.leading, trailing: systemMinimumLayoutMargins.trailing)
            guard view.window != nil, margin != reported else { return }
            reported = margin
            Task { @MainActor in onChange?(margin) }
        }
    }
}
#endif

/// Keeps what doesn't scroll sideways within the page's margins.
private struct PageMargins: ViewModifier {
    /// 1 keeps the content inside the margins, and -1 takes them back.
    let direction: CGFloat
    @Environment(\.pageMargin) private var margin

    func body(content: Content) -> some View {
        content
            .padding(.leading, direction * margin.leading)
            .padding(.trailing, direction * margin.trailing)
    }
}

/// Starts and ends a sideways row at the page's margins while it still scrolls edge to edge.
private struct PageScrollMargins: ViewModifier {
    @Environment(\.pageMargin) private var margin

    func body(content: Content) -> some View {
        content
            .contentMargins(.leading, margin.leading, for: .scrollContent)
            .contentMargins(.trailing, margin.trailing, for: .scrollContent)
    }
}

public extension View {
    /// Reads the system's page margin once, at the app's root.
    func readsPageMargin() -> some View {
        modifier(PageMarginReader())
    }

    /// Lines content up with the page's title and search field.
    func pageMargins() -> some View {
        modifier(PageMargins(direction: 1))
    }

    /// Lets a sideways row reach the screen's edges from inside content that keeps the page's margins.
    func reachesPastPageMargins() -> some View {
        modifier(PageMargins(direction: -1))
    }

    /// Lines a sideways row's first and last items up with the page's title and search field.
    func pageScrollMargins() -> some View {
        modifier(PageScrollMargins())
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            Text(verbatim: "In line with the title")
                .frame(maxWidth: .infinity, alignment: .leading)
                .pageMargins()
        }
        .navigationTitle(Text(verbatim: "Title"))
    }
    .readsPageMargin()
}
