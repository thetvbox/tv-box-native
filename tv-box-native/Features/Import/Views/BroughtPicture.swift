import SwiftUI
import TVBoxDesignSystem
import UIKit

/// A photo or screenshot the member brought, drawn at the size it's shown.
struct BroughtPicture: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        Palette.quietFill
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipped()
            .animation(.easeOut, value: image)
            .accessibilityHidden(true)
            .task(id: data) {
                image = await UIImage(data: data)?.byPreparingThumbnail(ofSize: ImportViewConstants.pictureSize)
            }
    }
}

#Preview {
    BroughtPicture(data: Data())
        .frame(width: ImportViewConstants.showcasePosterWidth, height: ImportViewConstants.showcasePosterWidth)
}
