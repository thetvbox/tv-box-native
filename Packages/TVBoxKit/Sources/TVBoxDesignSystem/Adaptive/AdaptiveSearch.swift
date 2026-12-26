#if os(iOS)
import SwiftUI

public extension View {
    /// Takes the suggestions away as typing starts on an iOS 18 iPhone, which can leave them over the results; nowhere else needs it.
    func dismissesLingeringSuggestions(when isTyping: Bool, in sizeClass: UserInterfaceSizeClass?) -> some View {
        modifier(LingeringSuggestions(isTyping: isTyping && LingeringSuggestions.happen && sizeClass == .compact))
    }
}

private struct LingeringSuggestions: ViewModifier {
    /// Hiding them on an iPad with iOS 27 takes the whole page away with them, so only the system that needs it does.
    static let happen = if #available(iOS 26, *) { false } else { true }
    let isTyping: Bool
    @State private var isHidden = false

    func body(content: Content) -> some View {
        content
            .searchSuggestions(isHidden ? .hidden : .automatic, for: .menu)
            .task(id: isTyping) {
                isHidden = isTyping
                guard isTyping, (try? await Task.sleep(for: Self.opening)) != nil else { return }
                // Asked again, since iOS 18 misses a letter typed while the field is still opening.
                isHidden = false
                try? await Task.sleep(for: Self.frame)
                isHidden = true
            }
    }

    private static let opening: Duration = .milliseconds(openingMilliseconds)
    private static let openingMilliseconds = 500
    private static let frame: Duration = .milliseconds(frameMilliseconds)
    private static let frameMilliseconds = 50
}
#endif
