import SwiftUI
import TVBoxSocial

extension EnvironmentValues {
    /// The namespace a people stack's posters zoom from into Show Detail, when the stack has one.
    @Entry var peopleZoom: Namespace.ID?

    /// Everyone's pictures; previews leave it unset and show initials.
    @Entry var memberPictures: MemberPictures?

    /// The people stack a view sits in, for menus and buttons that push where a link inside a row can't.
    @Entry var peopleStack: PeopleStack?
}

/// A stack of people pages that menus and buttons push onto.
@MainActor
final class PeopleStack {
    private let push: (PeopleRoute) -> Void

    init(push: @escaping (PeopleRoute) -> Void) {
        self.push = push
    }

    /// One of the app's tabs, whose path lives in the app's routes.
    convenience init(routes: AppRoutes, path: ReferenceWritableKeyPath<AppRoutes, [PeopleRoute]>) {
        self.init { routes[keyPath: path].append($0) }
    }

    func open(_ route: PeopleRoute) {
        push(route)
    }
}

extension View {
    /// Marks this poster as where its show's page zooms out of, in the stack's zoom namespace.
    func zoomSource(_ id: String) -> some View {
        modifier(ZoomSource(id: id))
    }
}

/// Makes a view a zoom source in the stack's namespace; in a stack that doesn't zoom, its own namespace leaves it inert.
private struct ZoomSource: ViewModifier {
    let id: String
    @Environment(\.peopleZoom) private var zoom
    @Namespace private var inert

    func body(content: Content) -> some View {
        content.matchedTransitionSource(id: id, in: zoom ?? inert)
    }
}
