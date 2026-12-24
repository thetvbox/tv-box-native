import SwiftUI
import TVBoxData

extension EnvironmentValues {
    /// Where artwork comes from; previews leave it unset and show placeholders.
    @Entry var imagePipeline: ImagePipeline?
}

/// Artwork from the web, decoded at the size it's drawn and cached, filling its frame with a placeholder until it arrives.
struct RemoteImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder var placeholder: () -> Placeholder
    @Environment(\.imagePipeline) private var pipeline
    @Environment(\.displayScale) private var displayScale
    @State private var loaded: LoadedImage?
    @State private var pixelSize = 0

    var body: some View {
        Color.clear
            .overlay {
                if let image = shown {
                    Image(decorative: image, scale: displayScale)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    placeholder()
                }
            }
            .animation(.easeOut, value: loaded?.url)
            .onGeometryChange(for: CGFloat.self) { proxy in
                max(proxy.size.width, proxy.size.height)
            } action: { points in
                pixelSize = ImagePipeline.pixelSize(forPoints: points, scale: displayScale)
            }
            .task(id: Request(url: url, pixelSize: pixelSize)) { await load() }
    }

    /// The loaded image, or one already in memory at this size or another, so artwork seen before never flashes its placeholder.
    private var shown: CGImage? {
        if let loaded, loaded.url == url { return loaded.image }
        guard let url, let pipeline else { return nil }
        return pipeline.cachedImage(for: url, pixelSize: pixelSize) ?? pipeline.latestCachedImage(for: url)
    }

    private func load() async {
        guard let url, let pipeline, pixelSize > 0 else { return }
        guard let image = await pipeline.image(for: url, pixelSize: pixelSize), !Task.isCancelled else { return }
        loaded = LoadedImage(url: url, image: image)
    }
}

extension RemoteImage where Placeholder == EmptyView {
    init(url: URL?) {
        self.init(url: url) { EmptyView() }
    }
}

/// Which image to load: a new URL, or the same one drawn at a new size.
private struct Request: Equatable {
    let url: URL?
    let pixelSize: Int

    static func == (lhs: Request, rhs: Request) -> Bool {
        lhs.url == rhs.url && lhs.pixelSize == rhs.pixelSize
    }
}

/// An image and the URL it came from, so a reused view never shows the last show's artwork.
private struct LoadedImage {
    let url: URL
    let image: CGImage
}

#Preview {
    RemoteImage(url: nil) {
        Color.gray
    }
    .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
    .frame(width: ShowsViewConstants.gridMinimumWidth)
}
