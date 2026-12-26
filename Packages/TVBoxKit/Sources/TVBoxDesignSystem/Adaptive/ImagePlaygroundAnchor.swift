#if os(iOS)
import ImagePlayground
import SwiftUI
import UIKit

/// Where Image Playground opens from. SwiftUI's own sheet starts its process on the tap, which takes seconds, so this starts it before.
@available(iOS 18.1, *)
struct ImagePlaygroundAnchor: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onCreate: (URL) -> Void

    func makeUIViewController(context: Context) -> ImagePlaygroundHost {
        ImagePlaygroundHost()
    }

    func updateUIViewController(_ host: ImagePlaygroundHost, context: Context) {
        host.onCreate = onCreate
        host.onClose = { isPresented = false }
        if isPresented { host.open() }
    }
}

/// Sits out of sight on the page, holding the next Image Playground with its view already loaded.
@available(iOS 18.1, *)
final class ImagePlaygroundHost: UIViewController {
    var onCreate: (URL) -> Void = { _ in }
    var onClose: () -> Void = {}
    private var ready: ImagePlaygroundViewController?
    private var isOpen = false
    private static let pictureSide: CGFloat = 1_024

    /// Waits for the page's own entrance to finish, so getting ready never makes it stutter.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        prepare()
    }

    func open() {
        guard !isOpen else { return }
        isOpen = true
        prepare()
        guard let playground = ready else {
            Task { close() }
            return
        }
        ready = nil
        present(playground, animated: true)
        playground.presentationController?.delegate = self
    }

    private func prepare() {
        guard ready == nil, ImagePlaygroundViewController.isAvailable else { return }
        let playground = ImagePlaygroundViewController()
        playground.delegate = self
        if #available(iOS 27, *) {
            // Profile pictures are round, so a square picture loses the least.
            playground.options.sizeSpecification = .closest(to: CGSize(width: Self.pictureSide, height: Self.pictureSide))
        }
        playground.loadViewIfNeeded()
        // Seen only if Image Playground is still starting when it slides up, in place of a blank sheet.
        let opening = UIContentUnavailableView(configuration: .loading())
        opening.frame = playground.view.bounds
        opening.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        playground.view.insertSubview(opening, at: 0)
        ready = playground
    }

    private func close() {
        isOpen = false
        onClose()
        prepare()
    }
}

@available(iOS 18.1, *)
extension ImagePlaygroundHost: ImagePlaygroundViewController.Delegate, UIAdaptivePresentationControllerDelegate {
    func imagePlaygroundViewController(_ playground: ImagePlaygroundViewController, didCreateImageAt imageURL: URL) {
        onCreate(imageURL)
        playground.dismiss(animated: true) { self.close() }
    }

    func imagePlaygroundViewControllerDidCancel(_ playground: ImagePlaygroundViewController) {
        playground.dismiss(animated: true) { self.close() }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        close()
    }
}

@available(iOS 18.1, *)
#Preview {
    @Previewable @State var isPresented = false
    Button("Create an Image") { isPresented = true }
        .background { ImagePlaygroundAnchor(isPresented: $isPresented) { _ in } }
}
#endif
