import SwiftUI

/// A row of cards that scrolls sideways and settles on a card, inset to the page's margins, like the shelves in the TV app.
public struct Shelf<Content: View>: View {
    private let isLazy: Bool
    private let content: Content

    /// Not lazy for a few cards of uneven heights, which a lazy row would squeeze to the height of its first.
    public init(isLazy: Bool = true, @ViewBuilder content: () -> Content) {
        self.isLazy = isLazy
        self.content = content()
    }

    public var body: some View {
        ScrollView(.horizontal) {
            Group {
                if isLazy {
                    LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) { content }
                } else {
                    HStack(alignment: .top, spacing: Metrics.spacingSmall) { content }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .pageScrollMargins()
    }
}

#Preview {
    Shelf {
        ForEach(PersonTint.choices) { choice in
            RoundedRectangle(cornerRadius: Metrics.cardCornerRadius)
                .fill(PersonTint.gradient(choice.color))
                .frame(width: Metrics.controlHeight, height: Metrics.controlHeight)
        }
    }
}
