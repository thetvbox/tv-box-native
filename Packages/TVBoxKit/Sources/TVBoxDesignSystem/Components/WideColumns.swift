import SwiftUI

/// Tells a page whether it has room for two columns: a regular-width size class and enough width for both.
private struct TwoColumnFit: ViewModifier {
    @Binding var fits: Bool
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .onChange(of: sizeClass == .regular && width >= Metrics.twoColumnMinimumWidth, initial: true) { _, wide in
                fits = wide
            }
    }
}

public extension View {
    /// Sets `fits` whenever the view gains or loses room for two columns side by side.
    func fitsTwoColumns(_ fits: Binding<Bool>) -> some View {
        modifier(TwoColumnFit(fits: fits))
    }
}

/// A page's main content beside its supporting content where there's room, as Music's album pages on iPad, else stacked.
public struct WideColumns<Leading: View, Trailing: View>: View {
    private let spacing: CGFloat
    private let leading: Leading
    private let trailing: Trailing
    @State private var isWide = false

    public init(spacing: CGFloat = Metrics.spacingLarge, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.spacing = spacing
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        let layout = isWide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: spacing))
            : AnyLayout(VStackLayout(spacing: spacing))
        layout {
            // Equal halves, so the open iPhone Duo's fold falls between the columns.
            leading.frame(maxWidth: .infinity, alignment: .top)
            trailing.frame(maxWidth: .infinity, alignment: .top)
        }
        .fitsTwoColumns($isWide)
    }
}

#Preview {
    ScrollView {
        WideColumns {
            Text(verbatim: "Main")
        } trailing: {
            Text(verbatim: "Supporting")
        }
        .padding()
    }
}
