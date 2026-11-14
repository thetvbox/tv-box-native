import SwiftUI

extension EnvironmentValues {
    /// The namespace a people stack's posters zoom from into Show Detail, when the stack has one.
    @Entry var peopleZoom: Namespace.ID?

    /// The people stack a view sits in, for menus, where links don't navigate.
    @Entry var peopleStack: PeopleStack?
}

/// One tab's stack of people pages, which menus push onto.
@MainActor
final class PeopleStack {
    private let routes: AppRoutes
    private let path: ReferenceWritableKeyPath<AppRoutes, [PeopleRoute]>

    init(routes: AppRoutes, path: ReferenceWritableKeyPath<AppRoutes, [PeopleRoute]>) {
        self.routes = routes
        self.path = path
    }

    func open(_ route: PeopleRoute) {
        routes[keyPath: path].append(route)
    }
}

extension View {
    /// Marks this poster as where its show's page zooms out of, in the stack's zoom namespace.
    func zoomSource(_ id: String) -> some View {
        modifier(ZoomSource(id: id))
    }
}

/// Makes a view a zoom source when the stack it sits in zooms.
private struct ZoomSource: ViewModifier {
    let id: String
    @Environment(\.peopleZoom) private var zoom

    func body(content: Content) -> some View {
        if let zoom {
            content.matchedTransitionSource(id: id, in: zoom)
        } else {
            content
        }
    }
}
