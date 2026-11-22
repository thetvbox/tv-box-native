import SwiftUI
import UIKit

extension View {
    /// Covers the whole scene, sheets and alerts included, while the app is in the app switcher with the lock on.
    func privacyWindow(_ covered: Bool) -> some View {
        background(PrivacyWindowAnchor(covered: covered))
    }
}

/// Finds the scene this view lives in and shows or hides a cover window above everything in it.
private struct PrivacyWindowAnchor: UIViewRepresentable {
    let covered: Bool

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let covered = covered
        let coordinator = context.coordinator
        // The view joins its window after the first update, so the scene is looked up once layout has run.
        Task { @MainActor in
            coordinator.show(covered, in: uiView.window?.windowScene)
        }
    }

    func makeCoordinator() -> PrivacyWindowCoordinator {
        PrivacyWindowCoordinator()
    }
}

/// Owns the cover window, made the first time it's needed and kept hidden otherwise.
@MainActor
final class PrivacyWindowCoordinator {
    private var window: UIWindow?

    func show(_ covered: Bool, in scene: UIWindowScene?) {
        guard covered else {
            window?.isHidden = true
            return
        }
        guard let scene else { return }
        let cover = window ?? makeWindow(in: scene)
        window = cover
        cover.isHidden = false
    }

    private func makeWindow(in scene: UIWindowScene) -> UIWindow {
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = .alert + 1
        cover.rootViewController = UIHostingController(rootView: PrivacyCoverView())
        cover.rootViewController?.view.backgroundColor = .clear
        return cover
    }
}
