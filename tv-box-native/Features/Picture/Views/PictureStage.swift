import SwiftUI
import TVBoxDesignSystem
import TVBoxSocial

/// The picture as everyone will see it, in its circle: drag to move it and pinch to zoom, like framing a contact's photo.
struct PictureStage: View {
    let draft: PictureDraft
    let tint: Color
    /// Where the picture was when the finger came down, and nil again once a drag ends or iOS cuts it short.
    @GestureState private var start: CGSize?
    @GestureState private var startZoom: CGFloat?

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
        .accessibilityAdjustableAction(adjustZoom)
        .accessibilityIdentifier(AccessibilityID.Picture.stage)
    }

    private func adjustZoom(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: draft.setZoom(draft.zoom + PictureViewConstants.zoomStep)
        case .decrement: draft.setZoom(draft.zoom - PictureViewConstants.zoomStep)
        @unknown default: break
        }
    }

    private func drag(side: CGFloat) -> some Gesture {
        DragGesture()
            .updating($start) { _, start, _ in start = start ?? draft.offset }
            .onChanged { drag in
                let from = start ?? draft.offset
                draft.move(to: CGSize(
                    width: from.width + drag.translation.width / side, height: from.height + drag.translation.height / side
                ))
            }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .updating($startZoom) { _, start, _ in start = start ?? draft.zoom }
            .onChanged { pinch in draft.setZoom((startZoom ?? draft.zoom) * pinch.magnification) }
    }
}

#Preview {
    if let image = PictureEmoji.image(of: "🍿") {
        PictureStage(draft: PictureDraft(sticker: image), tint: PersonTint.color(for: "jordan"))
    }
}
