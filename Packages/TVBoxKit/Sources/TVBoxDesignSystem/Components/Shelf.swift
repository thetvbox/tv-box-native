import SwiftUI

/// A row of cards that scrolls sideways and settles on a card, inset to the page's margins, like the shelves in the TV app.
public struct Shelf<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                content
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
    }
}
