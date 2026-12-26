import Foundation
import TVBoxCore

/// Each case renders as a full screen in RootView.
public enum AuthPhase: Equatable {
    /// Resolving the current session on launch or after a sign-in attempt.
    case loading

    /// The account lookup failed.
    case accountError(message: String)

    /// No session; shows sign-in.
    case signedOut

    /// A session exists but no `public.users` row matched it yet.
    case linkOrCreate

    /// A matched user who never gave a birthday.
    case onboarding(AppUser)

    /// Signed in and fully set up.
    case ready(AppUser)

    /// True once the person is signed in and fully set up.
    public nonisolated var isReady: Bool {
        if case .ready = self { return true }
        return false
    }
}
