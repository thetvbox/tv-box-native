import ImagePlayground
import SwiftUI

public extension View {
    /// Apple's Image Playground, loaded while the page it opens from is on screen so it slides up at once; before iOS 18.1 it never opens.
    @ViewBuilder
    func adaptiveImagePlayground(isPresented: Binding<Bool>, onCreate: @escaping (URL) -> Void) -> some View {
        #if os(iOS)
        if #available(iOS 18.1, *) {
            background { ImagePlaygroundAnchor(isPresented: isPresented, onCreate: onCreate).accessibilityHidden(true) }
        } else {
            self
        }
        #else
        self
        #endif
    }
}

/// Shows its content only on a device that has Image Playground, with Apple Intelligence turned on.
public struct WithImagePlayground<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        if #available(iOS 18.1, macOS 15.1, *) {
            Supported(content: content)
        }
    }
}

@available(iOS 18.1, macOS 15.1, *)
private struct Supported<Content: View>: View {
    let content: Content
    @Environment(\.supportsImagePlayground) private var isSupported

    var body: some View {
        if isSupported { content }
    }
}

#Preview {
    WithImagePlayground { Text(verbatim: "Image Playground") }
}
