import StoreKit
import SwiftUI
import TVBoxShell

extension View {
    /// Asks for an App Store rating with Apple's own prompt once it's due and the member has paused somewhere quiet.
    func asksForRating(_ prompt: RatingPrompt, atRest: Bool) -> some View {
        modifier(RatingRequest(prompt: prompt, atRest: atRest))
    }
}

/// Apple decides whether the prompt really shows: at most three times a year, and never for someone who turned it off.
private struct RatingRequest: ViewModifier {
    let prompt: RatingPrompt
    let atRest: Bool
    @Environment(\.requestReview) private var requestReview

    func body(content: Content) -> some View {
        content.task(id: prompt.isDue && atRest) {
            guard prompt.isDue, atRest else { return }
            try? await Task.sleep(for: ShellViewConstants.ratingPause)
            guard !Task.isCancelled else { return }
            requestReview()
            prompt.asked()
        }
    }
}
