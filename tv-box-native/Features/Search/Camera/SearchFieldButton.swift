import SwiftUI
import UIKit

extension View {
    /// Puts a button inside the page's search field, at its end, while nothing is typed; SwiftUI has no place for one there.
    func searchFieldButton(
        _ title: LocalizedStringResource, systemImage: String, identifier: String, isShown: Bool, action: @escaping () -> Void
    ) -> some View {
        background {
            SearchFieldButton(
                title: String(localized: title), systemImage: systemImage, identifier: identifier, isShown: isShown, action: action
            )
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
        }
    }
}

/// Reaches the system's own search field from the page under it and gives it the button as its trailing view.
private struct SearchFieldButton: UIViewControllerRepresentable {
    let title: String
    let systemImage: String
    let identifier: String
    let isShown: Bool
    let action: () -> Void

    func makeUIViewController(context: Context) -> Installer {
        Installer()
    }

    func updateUIViewController(_ installer: Installer, context: Context) {
        installer.action = action
        installer.isShown = isShown
        installer.button.accessibilityLabel = title
        installer.button.accessibilityIdentifier = identifier
        installer.button.setImage(UIImage(systemName: systemImage), for: .normal)
        installer.install()
    }

    final class Installer: UIViewController {
        var action: () -> Void = {}
        var isShown = true
        let button = UIButton(type: .system)

        override func viewDidLoad() {
            super.viewDidLoad()
            button.tintColor = .label
            button.frame.size = SearchViewConstants.fieldButtonSize
            button.showsLargeContentViewer = true
            button.addInteraction(UILargeContentViewerInteraction())
            button.addAction(UIAction { [weak self] _ in self?.action() }, for: .primaryActionTriggered)
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            install()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            install()
        }

        /// The field belongs to one of the pages around this one, and only once the bar has been made.
        func install() {
            loadViewIfNeeded()
            let pages = sequence(first: self as UIViewController, next: \.parent)
            guard let field = pages.lazy.compactMap({ $0.navigationItem.searchController?.searchBar.searchTextField }).first else { return }
            if field.rightView !== button { field.rightView = button }
            // The field's own clear button takes the place once something is typed.
            field.rightViewMode = isShown ? .always : .never
        }
    }
}

#Preview {
    @Previewable @State var query = ""
    NavigationStack {
        List {}
            .navigationTitle(Text(verbatim: "Search"))
            .searchFieldButton("Camera", systemImage: SearchViewConstants.Symbol.camera, identifier: "", isShown: query.isEmpty) {}
    }
    .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
}
