import SwiftUI
import TVBoxDesignSystem

/// A full-screen page lit by the year's artwork; it plays in when half shows, or is just there under Reduce Motion and at
/// accessibility sizes.
struct RecapPage<Content: View>: View {
    let backdrop: RecapBackdrop.Style
    let height: CGFloat
    let insets: EdgeInsets
    @ViewBuilder let content: (Bool) -> Content
    @State private var played = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        content(played || reduceMotion || typeSize.isAccessibilitySize)
            .environment(\.recapRoom, height - insets.top - insets.bottom - Metrics.spacingLarge * Metrics.sides)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(maxWidth: RecapViewConstants.readableWidth)
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.top, insets.top + Metrics.spacingLarge)
            .padding(.bottom, insets.bottom + Metrics.spacingLarge)
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(.white)
            .background { RecapBackdrop(style: backdrop) }
            .onScrollVisibilityChange(threshold: RecapViewConstants.revealThreshold) { visible in
                if visible { played = true }
            }
    }
}

/// One page per swipe, except at accessibility text sizes, where a page can outgrow the screen and scrolls freely.
struct RecapPaging: ScrollTargetBehavior {
    let pages: Bool

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        if pages { PagingScrollTargetBehavior.paging.updateTarget(&target, context: context) }
    }
}

#Preview {
    RecapPage(backdrop: .glow(nil), height: 800, insets: EdgeInsets()) { played in
        RecapHeading("Most Watched")
            .recapReveal(played)
    }
}
