import SwiftUI
import TVBoxData
import UIKit

/// The emoji keyboard with no text to type: what's tapped comes back as a picture. Apple gives apps no other way to a Memoji.
struct MemojiKeyboard: UIViewRepresentable {
    @Binding var isUp: Bool
    let onPick: (CGImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UITextView {
        let field = EmojiField()
        field.delegate = context.coordinator
        field.supportsAdaptiveImageGlyph = true
        field.allowsEditingTextAttributes = true
        field.backgroundColor = .clear
        field.textColor = .clear
        field.tintColor = .clear
        field.accessibilityLabel = String(localized: "Memoji or Emoji")
        field.accessibilityHint = String(localized: "Pick one on the keyboard.")
        return field
    }

    func updateUIView(_ field: UITextView, context: Context) {
        context.coordinator.onPick = onPick
        context.coordinator.onClose = { isUp = false }
        guard isUp != field.isFirstResponder else { return }
        // The field joins its window after this pass, and can't take the keyboard before.
        Task { _ = isUp ? field.becomeFirstResponder() : field.resignFirstResponder() }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var onPick: (CGImage) -> Void = { _ in }
        var onClose: () -> Void = {}

        func textViewDidChange(_ field: UITextView) {
            // Letters still being put together by a keyboard aren't a pick yet.
            guard field.markedTextRange == nil, field.attributedText.length > 0 else { return }
            let picked = PickedGlyph.image(in: field.attributedText)
            field.attributedText = nil
            if let picked { onPick(picked) }
        }

        func textViewDidEndEditing(_ field: UITextView) {
            onClose()
        }
    }
}

/// A text field that opens on the emoji keyboard when the member has it, whatever they typed with last.
private final class EmojiField: UITextView {
    override var textInputContextIdentifier: String? { "" }

    /// Only there for VoiceOver while its keyboard is up.
    override var isAccessibilityElement: Bool {
        get { isFirstResponder }
        set {}
    }

    override var textInputMode: UITextInputMode? {
        UITextInputMode.activeInputModes.first { $0.primaryLanguage == PictureViewConstants.emojiKeyboard } ?? super.textInputMode
    }
}

/// What was tapped on the keyboard, as an image.
private enum PickedGlyph {
    static func image(in text: NSAttributedString) -> CGImage? {
        var found: CGImage?
        let whole = NSRange(location: 0, length: text.length)
        text.enumerateAttributes(in: whole) { attributes, _, stop in
            if let glyph = attributes[.adaptiveImageGlyph] as? NSAdaptiveImageGlyph {
                found = ImagePipeline.downsample(glyph.imageContent, pixelSize: PictureViewConstants.stickerPixels)
            } else if let attachment = attributes[.attachment] as? NSTextAttachment {
                let data = attachment.contents ?? attachment.fileWrapper?.regularFileContents
                found = attachment.image?.cgImage
                    ?? data.flatMap { ImagePipeline.downsample($0, pixelSize: PictureViewConstants.stickerPixels) }
            }
            if found != nil { stop.pointee = true }
        }
        return found ?? text.string.last(where: PictureEmoji.isEmoji).flatMap(PictureEmoji.image)
    }
}

#Preview {
    @Previewable @State var isUp = true
    MemojiKeyboard(isUp: $isUp) { _ in }
}
