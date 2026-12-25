import SwiftUI
import TVBoxDesignSystem
import TVBoxSocial

/// The picture as everyone will see it, in its circle: drag to move it and pinch to zoom, like framing a contact's photo.
struct PictureStage: View {
    let draft: PictureDraft
    let tint: Color
    /// Where the picture was when the finger came down, or nil between drags.
    @State private var start: CGSize?
    @State private var startZoom: CGFloat?

    var body: some View {
        let side = PictureViewConstants.stageSize
        ZStack {
            PersonTint.gradient(tint)
            Image(decorative: draft.image, scale: 1)
                .resizable()
                .frame(width: draft.drawnSize.width * side, height: draft.drawnSize.height * side)
                .offset(x: draft.offset.width * side, y: draft.offset.height * side)
        }
        .frame(width: side, height: side)
        .clipShape(.circle)
        .contentShape(.circle)
        .highPriorityGesture(drag(side: side).simultaneously(with: pinch))
        .accessibilityElement()
        .accessibilityLabel(Text("Your New Picture"))
        .accessibilityValue(Text(draft.zoom, format: .percent.precision(.fractionLength(0))))
        .accessibilityHint(Text("Zooms in or out."))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: draft.setZoom(draft.zoom + PictureViewConstants.zoomStep)
            case .decrement: draft.setZoom(draft.zoom - PictureViewConstants.zoomStep)
            @unknown default: break
            }
        }
        .accessibilityIdentifier(AccessibilityID.Picture.stage)
    }

    private func drag(side: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { drag in
                let from = start ?? draft.offset
                start = from
                draft.move(to: CGSize(
                    width: from.width + drag.translation.width / side, height: from.height + drag.translation.height / side
                ))
            }
            .onEnded { _ in start = nil }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { pinch in
                let from = startZoom ?? draft.zoom
                startZoom = from
                draft.setZoom(from * pinch.magnification)
            }
            .onEnded { _ in startZoom = nil }
    }
}

#Preview {
    if let image = PictureEmoji.image(of: "🍿") {
        PictureStage(draft: PictureDraft(sticker: image), tint: PersonTint.color(for: "jordan"))
    }
}
