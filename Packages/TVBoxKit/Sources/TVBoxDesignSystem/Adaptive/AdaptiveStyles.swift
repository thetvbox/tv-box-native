import SwiftUI

/// The one place the app reaches past iOS 18: Liquid Glass and newer system touches from iOS 26, iOS 18's own look before.
public extension View {
    /// A filled action button: prominent Liquid Glass, or iOS 18's filled capsule.
    @ViewBuilder func prominentActionStyle(fill: Color = Palette.prominentFill) -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent).tint(fill)
        } else {
            buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(fill)
        }
    }

    /// A quieter action button beside a prominent one, a circle for a glyph alone: Liquid Glass, or iOS 18's tint.
    @ViewBuilder func secondaryActionStyle(shape: ButtonBorderShape = .capsule) -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glass).buttonBorderShape(shape)
        } else {
            buttonStyle(.bordered).buttonBorderShape(shape)
        }
    }

    /// A floating surface in the given shape: Liquid Glass, or iOS 18's regular material.
    @ViewBuilder func adaptiveGlass(in shape: some Shape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }

    #if os(iOS)
    /// Keeps content under the navigation bar while the page scrolls beneath it: part of the bar's own fade, or iOS 18's bar material.
    @ViewBuilder func adaptiveTopBar(@ViewBuilder content: () -> some View) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .top, spacing: 0, content: content)
        } else {
            safeAreaInset(edge: .top, spacing: 0) { content().background(.bar) }
        }
    }

    /// Keeps a page's main button at its foot while the page fades out beneath it, or passes under iOS 18's bar material.
    @ViewBuilder func adaptiveBottomBar(@ViewBuilder content: () -> some View) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .bottom, spacing: 0, content: content)
        } else {
            safeAreaInset(edge: .bottom, spacing: 0) { content().frame(maxWidth: .infinity).background(.bar) }
        }
    }

    /// Hides the soft fade where content scrolls under a bar; iOS 18 has no such fade.
    @ViewBuilder func hidesScrollEdgeEffect(for edges: Edge.Set) -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectHidden(true, for: edges)
        } else {
            self
        }
    }

    /// Mirrors artwork under the bars beside it; on iOS 18 the artwork simply stops at its edge.
    @ViewBuilder func extendsBackgroundUnderBars() -> some View {
        if #available(iOS 26, *) {
            backgroundExtensionEffect()
        } else {
            self
        }
    }

    /// Lines page margins inside a grouped list's row up with its headings and other rows; iOS 18 sets those in by the page's margin.
    @ViewBuilder func usesGroupedRowMargins() -> some View {
        if #available(iOS 26, *) {
            environment(\.pageMargin, PageMargin(leading: Metrics.groupedRowInset, trailing: Metrics.groupedRowInset))
        } else {
            self
        }
    }

    /// Sets a list beside another column in from it; iOS 27 keeps a list's own margin only at the screen's edge.
    @ViewBuilder func keepsMarginBesideColumn() -> some View {
        if #available(iOS 27, *) {
            modifier(MarginBesideColumn())
        } else {
            self
        }
    }

    /// Hides a list row's chevron; iOS 18 keeps it.
    @ViewBuilder func hidesNavigationLinkIndicator() -> some View {
        if #available(iOS 26, *) {
            navigationLinkIndicatorVisibility(.hidden)
        } else {
            self
        }
    }

    /// A tab's large title on the same row as its buttons; iPad's tab bar takes that row, so there the title gets its own.
    func titleBesideButtons() -> some View {
        modifier(TitleBesideButtons())
    }

    /// The line under a large title; iOS 18's bar has none, so it shows the title alone.
    @ViewBuilder func adaptiveNavigationSubtitle(_ subtitle: Text) -> some View {
        if #available(iOS 26, *) {
            navigationSubtitle(subtitle)
        } else {
            self
        }
    }

    /// The letter a section shows in the list's index; iOS 18's lists have no index.
    @ViewBuilder func adaptiveSectionIndexLabel(_ label: Text) -> some View {
        if #available(iOS 26, *) {
            sectionIndexLabel(label)
        } else {
            self
        }
    }

    /// Shows the list's letter index along its edge; iOS 18's lists have none.
    @ViewBuilder func showsSectionIndex() -> some View {
        if #available(iOS 26, *) {
            listSectionIndexVisibility(.visible)
        } else {
            self
        }
    }

    /// Keeps the bar and its buttons in place on scroll, where iOS 27 would tuck them away on iPhone Duo; earlier systems always do.
    @ViewBuilder func keepsNavigationBarOnScroll() -> some View {
        if #available(iOS 27, *) {
            toolbarMinimizationBehavior(.never, for: .navigationBar)
        } else {
            self
        }
    }

    /// Shrinks the tab bar while scrolling down; iOS 18's tab bar stays full size.
    @ViewBuilder func minimizesTabBarOnScroll() -> some View {
        if #available(iOS 26, *) {
            tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
    }
    #endif
}

#if os(iOS)
private struct MarginBesideColumn: ViewModifier {
    @Environment(\.pageMargin) private var margin

    func body(content: Content) -> some View {
        content
            .contentMargins(.leading, margin.leading, for: .scrollContent)
            // The list now holds that margin, so a row that keeps its own would stand in twice.
            .environment(\.pageMargin, PageMargin(leading: 0, trailing: margin.trailing))
    }
}

/// Follows the window's width, since an iPad window as narrow as a phone lays its bar out like one.
private struct TitleBesideButtons: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        content.toolbarTitleDisplayMode(sizeClass == .regular ? .large : .inlineLarge)
    }
}
#endif

/// Groups glass buttons so they render together on iOS 26; on iOS 18 it simply shows its content.
public struct AdaptiveGlassGroup<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

#Preview {
    AdaptiveGlassGroup {
        VStack {
            Button("Continue") {}
                .prominentActionStyle()
            Button("Not Now") {}
                .secondaryActionStyle()
        }
    }
    .padding()
    .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
}
