import SafariServices
import SwiftUI

/// A web page to open over the app, and the view it grows out of.
struct WebPage: Identifiable {
    let url: URL
    let source: String

    var id: String { source }
}

extension View {
    /// Opens a page in Safari's own in-app view, zooming out of what was tapped; its bar shares the page or moves it to the browser.
    func inAppBrowser(_ page: Binding<WebPage?>, from namespace: Namespace.ID) -> some View {
        fullScreenCover(item: page) { page in
            SafariPage(url: page.url)
                .ignoresSafeArea()
                .navigationTransition(.zoom(sourceID: page.source, in: namespace))
                .accessibilityIdentifier(AccessibilityID.browser)
        }
    }
}

/// Safari's in-app view, with the member's own sign-ins, reader, and content blockers.
private struct SafariPage: UIViewControllerRepresentable {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Closer {
        Closer()
    }

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let page = SFSafariViewController(url: url)
        page.dismissButtonStyle = .close
        page.delegate = context.coordinator
        return page
    }

    func updateUIViewController(_ page: SFSafariViewController, context: Context) {
        context.coordinator.close = { dismiss() }
    }

    /// Hears the page's own close button.
    final class Closer: NSObject, SFSafariViewControllerDelegate {
        var close: () -> Void = {}

        func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
            close()
        }
    }
}

#Preview {
    @Previewable @State var page: WebPage?
    @Previewable @Namespace var namespace
    Button("IMDb") { page = URL(string: "https://www.imdb.com").map { WebPage(url: $0, source: "imdb") } }
        .matchedTransitionSource(id: "imdb", in: namespace)
        .inAppBrowser($page, from: namespace)
}
