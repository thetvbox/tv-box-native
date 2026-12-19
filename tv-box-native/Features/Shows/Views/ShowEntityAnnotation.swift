import AppIntents
import SwiftUI
import TVBoxIntents

extension View {
    /// Tells Siri which show a poster is, so Ask Siri and "add this to my watchlist" know what's meant; iOS 27 reads it.
    func showEntity(_ id: Int) -> some View {
        modifier(ShowEntityAnnotation(id: id))
    }
}

private struct ShowEntityAnnotation: ViewModifier {
    let id: Int

    func body(content: Content) -> some View {
        if #available(iOS 27, *) {
            content.appEntityIdentifier(EntityIdentifier(for: ShowEntity.self, identifier: id))
        } else {
            content
        }
    }
}
