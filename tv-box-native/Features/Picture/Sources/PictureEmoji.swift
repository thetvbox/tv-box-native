import UIKit

/// Draws an emoji the member typed, large enough to be their picture.
enum PictureEmoji {
    static func image(of emoji: Character) -> CGImage? {
        let text = NSAttributedString(
            string: String(emoji), attributes: [.font: UIFont.systemFont(ofSize: PictureViewConstants.emojiSize)]
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: text.size(), format: format).image { _ in text.draw(at: .zero) }.cgImage
    }

    /// Whether it's a picture on the emoji keyboard, rather than a digit or a letter that merely can be one.
    static func isEmoji(_ character: Character) -> Bool {
        guard let first = character.unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation || (first.properties.isEmoji && character.unicodeScalars.count > 1)
    }
}
