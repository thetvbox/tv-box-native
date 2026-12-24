import SwiftUI
import TVBoxDesignSystem

/// Four corners the shape of a poster to aim with; they breathe while looking and glow while a picture is read.
struct PosterFrame: View {
    let isBusy: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        FrameCorners()
            .stroke(.white, style: StrokeStyle(lineWidth: SearchViewConstants.Camera.cornerWidth, lineCap: .round))
            .shadow(radius: Metrics.spacingTiny)
            .overlay { if isBusy { ReadingGlow(cornerRadius: SearchViewConstants.Camera.cornerRadius) } }
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .containerRelativeFrame(.horizontal) { width, _ in
                min(width * SearchViewConstants.Camera.frameShare, SearchViewConstants.Camera.widestFrame)
            }
            .phaseAnimator([false, true]) { corners, isResting in
                corners.scaleEffect(isResting && !reduceMotion && !isBusy ? SearchViewConstants.Camera.restingScale : 1)
            } animation: { _ in
                .easeInOut(duration: SearchViewConstants.Camera.breathSeconds)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The corners of a rounded rectangle, without the sides between them.
private nonisolated struct FrameCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let reach = rect.width * SearchViewConstants.Camera.cornerLength + SearchViewConstants.Camera.cornerRadius
        let radius = SearchViewConstants.Camera.cornerRadius
        var path = Path()
        for (corner, across, down) in [
            (CGPoint(x: rect.minX, y: rect.minY), 1.0, 1.0), (CGPoint(x: rect.maxX, y: rect.minY), -1.0, 1.0),
            (CGPoint(x: rect.maxX, y: rect.maxY), -1.0, -1.0), (CGPoint(x: rect.minX, y: rect.maxY), 1.0, -1.0)
        ] {
            path.move(to: CGPoint(x: corner.x + across * reach, y: corner.y))
            path.addArc(tangent1End: corner, tangent2End: CGPoint(x: corner.x, y: corner.y + down * reach), radius: radius)
            path.addLine(to: CGPoint(x: corner.x, y: corner.y + down * reach))
        }
        return path
    }
}

#Preview {
    HStack {
        PosterFrame(isBusy: false)
        PosterFrame(isBusy: true)
    }
    .background(.black)
}
