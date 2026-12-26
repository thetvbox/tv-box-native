import CoreGraphics

/// Sizes, limits, and SF Symbols of choosing a profile picture.
nonisolated enum PictureViewConstants {
    static let stageSize: CGFloat = 200
    /// How far the picture steps back while another photo loads over it.
    static let waitingOpacity = 0.35
    /// Photos are read no larger than this, plenty for a circle zoomed all the way in.
    static let photoPixels = 2_048
    static let stickerPixels = 640
    /// How large an emoji is drawn before it's shrunk to the circle.
    static let emojiSize: CGFloat = 480
    static let zoomStep: CGFloat = 0.25
    static let swatchSize: CGFloat = 34
    static let swatchRing: CGFloat = 2
    static let swatchGap: CGFloat = 4
    static let swatchesWidth: CGFloat = 400
    /// The edit badge on the picture's corner, as a share of the picture.
    static let badgeShare: CGFloat = 0.3
    static let badgeSymbolShare: CGFloat = 0.45
    static let badgeRing: CGFloat = 3
    /// The keyboard's name for emoji, in the list of the member's keyboards.
    static let emojiKeyboard = "emoji"

    enum Symbol {
        static let photos = "photo.on.rectangle"
        static let camera = "camera.fill"
        static let memoji = "face.smiling.inverse"
        static let create = "apple.image.playground.fill"
        static let initials = "textformat"
        static let edit = "pencil"
    }
}
