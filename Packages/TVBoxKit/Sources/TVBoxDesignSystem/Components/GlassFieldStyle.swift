import SwiftUI

public extension View {
    /// Wraps a text field in the app's standard Liquid Glass input surface.
    func glassField() -> some View {
        padding().glassEffect(in: .rect(cornerRadius: Metrics.controlCornerRadius))
    }

    /// Tags a glass element for morphing transitions only when a namespace is supplied.
    @ViewBuilder
    func glassID(_ id: String, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            glassEffectID(id, in: namespace)
        } else {
            self
        }
    }
}
