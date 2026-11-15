import SwiftUI
import TVBoxIntents
import UIKit
import WidgetKit

/// A show's poster from the App Group, or a quiet tile with the app's symbol before the app has saved one.
struct PosterView: View {
    let showID: Int

    var body: some View {
        if let image = UIImage(contentsOfFile: UpNextStore().posterURL(showID: showID).path(percentEncoded: false)) {
            Image(uiImage: image)
                .resizable()
                .widgetAccentedRenderingMode(.desaturated)
                .scaledToFill()
        } else {
            Rectangle()
                .fill(.quaternary)
                .overlay { Image(systemName: WidgetConstants.Symbol.app).foregroundStyle(.secondary) }
        }
    }
}
