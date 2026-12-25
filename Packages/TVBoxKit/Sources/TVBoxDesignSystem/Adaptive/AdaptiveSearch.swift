#if os(iOS)
import SwiftUI

public extension View {
    /// Takes the suggestions away as typing starts on an iOS 18 iPhone, which can leave them over the results; nowhere else needs it.
    func dismissesLingeringSuggestions(when isTyping: Bool, in sizeClass: UserInterfaceSizeClass?) -> some View {
        searchSuggestions(isTyping && SearchSuggestionsStyle.linger && sizeClass == .compact ? .hidden : .automatic, for: .menu)
    }
}

private enum SearchSuggestionsStyle {
    /// Hiding them on an iPad with iOS 27 takes the whole page away with them, so only the system that needs it does.
    static let linger = if #available(iOS 26, *) { false } else { true }
}
#endif
