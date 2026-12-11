import SwiftUI

/// The one place the app reaches past iOS 18: Liquid Glass and newer system touches from iOS 26, iOS 18's own look before.
public extension View {
    /// A filled action button: prominent Liquid Glass, or iOS 18's filled capsule.
    @ViewBuilder func prominentActionStyle() -> some View {
        if #available(iOS 26, macOS 26, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
        }
    }

    /// A quieter action button beside a prominent one: Liquid Glass, or iOS 18's tinted capsule.
    @ViewBuilder func secondaryActionStyle() -> some View {
        if #available(iOS 26, macOS 26, *) {
            buttonStyle(.glass)
        } else {
            buttonStyle(.bordered).buttonBorderShape(.capsule)
        }
    }

    /// A floating surface in the given shape: Liquid Glass, or iOS 18's regular material.
    @ViewBuilder func adaptiveGlass(in shape: some Shape) -> some View {
        if #available(iOS 26, macOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }

    #if os(iOS)
    /// Hides the soft fade where content scrolls under a bar; iOS 18 has no such fade.
    @ViewBuilder func hidesScrollEdgeEffect(for edges: Edge.Set) -> some View {
        if #available(iOS 26, macOS 26, *) {
            scrollEdgeEffectHidden(true, for: edges)
        } else {
            self
        }
    }

    /// Mirrors artwork under the bars beside it; on iOS 18 the artwork simply stops at its edge.
    @ViewBuilder func extendsBackgroundUnderBars() -> some View {
        if #available(iOS 26, macOS 26, *) {
            backgroundExtensionEffect()
        } else {
            self
        }
    }

    /// Hides a list row's chevron; iOS 18 keeps it.
    @ViewBuilder func hidesNavigationLinkIndicator() -> some View {
        if #available(iOS 26, macOS 26, *) {
            navigationLinkIndicatorVisibility(.hidden)
        } else {
            self
        }
    }

    /// The line under a large title; iOS 18's bar has none, so it shows the title alone.
    @ViewBuilder func adaptiveNavigationSubtitle(_ subtitle: Text) -> some View {
        if #available(iOS 26, *) {
            navigationSubtitle(subtitle)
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

/// Groups glass buttons so they render together on iOS 26; on iOS 18 it simply shows its content.
public struct AdaptiveGlassGroup<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        if #available(iOS 26, macOS 26, *) {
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
