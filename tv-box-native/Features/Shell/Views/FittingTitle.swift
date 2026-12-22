import SwiftUI
import TVBoxDesignSystem

extension View {
    /// A bar title for a name of any length: the system's own size when it fits, two smaller lines when it doesn't.
    func fittingNavigationTitle(_ title: Text) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { FittingTitle(title: title) }
            }
    }
}

/// The bar's title where a long name wraps and shrinks a little instead of ending in a "…".
private struct FittingTitle: View {
    let title: Text

    var body: some View {
        ViewThatFits(in: .horizontal) {
            title
                .font(.headline)
                .lineLimit(1)
            title
                .font(.footnote.weight(.semibold))
                .lineLimit(ShellViewConstants.barTitleLines)
                .minimumScaleFactor(ShellViewConstants.barTitleMinimumScale)
                .multilineTextAlignment(.center)
        }
        // The bar asks for one line's height, so the room for two is kept here; like the system's, a bar title stays one size.
        .frame(height: ShellViewConstants.barTitleHeight)
        .dynamicTypeSize(.large)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    NavigationStack {
        Color.clear
            .fittingNavigationTitle(Text(verbatim: "The Lord of the Rings: The Rings of Power"))
    }
}
