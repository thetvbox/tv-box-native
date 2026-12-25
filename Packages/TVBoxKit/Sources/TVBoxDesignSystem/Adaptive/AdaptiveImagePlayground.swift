import ImagePlayground
import SwiftUI

public extension View {
    /// Apple's Image Playground sheet, handing back the file it made; before iOS 18.1 it never opens.
    @ViewBuilder
    func adaptiveImagePlayground(isPresented: Binding<Bool>, onCreate: @escaping (URL) -> Void) -> some View {
        if #available(iOS 18.1, macOS 15.1, *) {
            imagePlaygroundSheet(isPresented: isPresented, onCompletion: onCreate)
        } else {
            self
        }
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
