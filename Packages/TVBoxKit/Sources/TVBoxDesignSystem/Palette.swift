import SwiftUI

/// Named colours from the design system's asset catalog, each with light, dark, and Increased Contrast versions of at least 4.5:1 contrast.
public nonisolated enum Palette {
    /// Fill behind white labels on prominent buttons.
    public static let prominentFill = Color("ProminentFill", bundle: .module)
    /// The near-black blue of Watch Time's night, for words on white over it.
    public static let night = Color("NightDeep", bundle: .module)

    /// Neutral fill for secondary buttons, dark on a light screen and light on a dark one, so the button stands out from the page.
    public static let secondaryFill = Color("SecondaryFill", bundle: .module)

    /// Label on `secondaryFill`: a fixed colour, because hierarchical styles like `.primary` turn vibrant on glass and lose contrast.
    public static let secondaryFillLabel = Color("SecondaryFillLabel", bundle: .module)

    /// A quiet grey a step off the page, behind artwork while it loads and under progress, matching the system's fifth grey.
    public static let quietFill = Color("QuietFill", bundle: .module)
    /// The system's own fill for a small control, see-through so it stands out from a page, a card, and a sheet's card alike.
    #if canImport(UIKit)
    public static let controlFill = Color(uiColor: .secondarySystemFill)
    #else
    public static let controlFill = Color(nsColor: .quaternaryLabelColor)
    #endif
    /// The label on a prominent fill, white in every appearance and contrast.
    public static let prominentFillLabel = Color("ProminentFillLabel", bundle: .module)
    /// A grey that carries a white label, for a swipe action that undoes something.
    public static let mutedActionFill = Color("MutedActionFill", bundle: .module)
    /// An indigo that carries a white label, for a second swipe action beside the accent one.
    public static let indigoActionFill = Color("IndigoActionFill", bundle: .module)

    /// Tint for text and controls on the plain background.
    public static let accent = Color("Accent", bundle: .module)

    /// The other person's colour when two members are compared, set apart from `accent` in every appearance.
    public static let companion = Color("Companion", bundle: .module)

    /// Text one step quieter than the primary label.
    public static let secondaryText = Color("SecondaryText", bundle: .module)
    /// A card on a grouped page, matching the system's grouped cells in each appearance.
    #if canImport(UIKit)
    public static let card = Color(uiColor: .secondarySystemGroupedBackground)
    /// The page behind grouped cards, matching a grouped list's background.
    public static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    #else
    // The package's tests also build on the Mac, which has no grouped cells.
    public static let card = Color(nsColor: .controlBackgroundColor)
    public static let groupedBackground = Color(nsColor: .windowBackgroundColor)
    #endif

    public static let error = Color("Error", bundle: .module)
    public static let success = Color("Success", bundle: .module)
}
