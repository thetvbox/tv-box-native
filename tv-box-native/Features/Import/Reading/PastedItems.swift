import Foundation
import TVBoxImport
import UniformTypeIdentifiers

/// What Paste hands over: copied screenshots and photos, and copied text such as a list from Notes.
enum PastedItems {
    static let types: [UTType] = [.image, .plainText]

    static func inputs(from providers: [NSItemProvider]) async -> [ImportInput] {
        var inputs: [ImportInput] = []
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier),
               let data = await load(provider, as: .image) {
                inputs.append(.image(data))
            } else if let data = await load(provider, as: .plainText), let text = String(data: data, encoding: .utf8) {
                inputs.append(.text(text))
            }
        }
        return inputs
    }

    private static func load(_ provider: NSItemProvider, as type: UTType) async -> Data? {
        await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: type) { data, _ in continuation.resume(returning: data) }
        }
    }
}
