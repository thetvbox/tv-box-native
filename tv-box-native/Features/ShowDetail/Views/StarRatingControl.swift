import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Five half-step stars set by a tap or a sideways slide, leaving vertical drags to the page; an estimate shows in grey.
struct StarRatingControl: View {
    let label: Text
    let rating: Double?
    var estimate: Double?
    var font: Font = .title2
    let onChange: (Double?) -> Void
    @State private var width: CGFloat = 0
    @State private var dragRating: Double?
    @State private var taps = 0

    var body: some View {
        HStack(spacing: ShowDetailViewConstants.starSpacing) {
            ForEach(0..<RatingScale.starCount, id: \.self) { index in
                star(RatingScale.fill(ofStar: index, for: dragRating ?? rating ?? estimate))
            }
        }
        .font(font)
        .frame(minHeight: Metrics.minimumTapTarget)
        .contentShape(.rect)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onTapGesture { location in
            let chosen = ratingAt(location.x)
            taps += 1
            onChange(chosen == rating ? nil : chosen)
        }
        .gesture(SidewaysPan { position in
            dragRating = ratingAt(position)
        } onEnd: { position in
            dragRating = nil
            onChange(ratingAt(position))
        } onCancel: {
            dragRating = nil
        })
        .sensoryFeedback(.selection, trigger: dragRating)
        .sensoryFeedback(.selection, trigger: taps)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(valueText)
        .accessibilityHint("Swipe up or down to change.")
        .accessibilityAdjustableAction(adjust)
    }

    /// VoiceOver's swipe up or down moves the rating by half a star.
    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        onChange(RatingScale.adjusted(rating, up: direction == .increment))
    }

    private func ratingAt(_ position: CGFloat) -> Double {
        RatingScale.rating(atFraction: width > 0 ? position / width : 0)
    }

    private func star(_ fill: StarFill) -> some View {
        Image(systemName: symbol(fill))
            .foregroundStyle(fill == .empty || showsEstimate ? Palette.secondaryText : Palette.accent)
            .contentTransition(.symbolEffect(.replace))
    }

    private func symbol(_ fill: StarFill) -> String {
        switch fill {
        case .full: ShowDetailViewConstants.Symbol.starFull
        case .half: ShowDetailViewConstants.Symbol.starHalf
        case .empty: ShowDetailViewConstants.Symbol.starEmpty
        }
    }

    private var showsEstimate: Bool {
        dragRating == nil && rating == nil && estimate != nil
    }

    private var valueText: Text {
        if rating == nil, let estimate {
            let stars = estimate.formatted(.number.precision(.fractionLength(0...ShowDetailViewConstants.ratingFractionDigits)))
            return Text("Not rated, estimated at \(stars) of 5 stars")
        }
        guard let rating else { return Text("Not rated") }
        let stars = rating.formatted(.number.precision(.fractionLength(0...ShowDetailViewConstants.ratingFractionDigits)))
        return Text("\(stars) of 5 stars")
    }
}

#Preview {
    @Previewable @State var rating: Double? = 3.5
    StarRatingControl(label: Text("Your rating"), rating: rating) { rating = $0 }
}
