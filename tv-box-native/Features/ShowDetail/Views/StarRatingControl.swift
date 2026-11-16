import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Five stars rated in half steps by tapping or sliding a finger across; tapping the current rating clears it.
struct StarRatingControl: View {
    let label: Text
    let rating: Double?
    var font: Font = .title2
    let onChange: (Double?) -> Void
    @State private var width: CGFloat = 0
    @GestureState private var dragRating: Double?

    var body: some View {
        HStack(spacing: ShowDetailViewConstants.starSpacing) {
            ForEach(0..<RatingScale.starCount, id: \.self) { index in
                star(RatingScale.fill(ofStar: index, for: dragRating ?? rating))
            }
        }
        .font(font)
        .contentShape(.rect)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onTapGesture { location in
            let chosen = ratingAt(location.x)
            onChange(chosen == rating ? nil : chosen)
        }
        .simultaneousGesture(slide)
        .sensoryFeedback(.selection, trigger: dragRating)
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

    /// A sideways slide sets the rating as it goes; a vertical one belongs to the page's scrolling, and a cancelled one rates nothing.
    private var slide: some Gesture {
        DragGesture(minimumDistance: ShowDetailViewConstants.ratingTapSlop)
            .updating($dragRating) { value, state, _ in
                guard isSideways(value) else { return }
                state = ratingAt(value.location.x)
            }
            .onEnded { value in
                guard isSideways(value) else { return }
                onChange(ratingAt(value.location.x))
            }
    }

    private func isSideways(_ value: DragGesture.Value) -> Bool {
        abs(value.translation.width) > abs(value.translation.height)
    }

    private func ratingAt(_ position: CGFloat) -> Double {
        RatingScale.rating(atFraction: width > 0 ? position / width : 0)
    }

    private func star(_ fill: StarFill) -> some View {
        Image(systemName: symbol(fill))
            .foregroundStyle(fill == .empty ? Palette.secondaryText : Palette.accent)
            .contentTransition(.symbolEffect(.replace))
    }

    private func symbol(_ fill: StarFill) -> String {
        switch fill {
        case .full: ShowDetailViewConstants.Symbol.starFull
        case .half: ShowDetailViewConstants.Symbol.starHalf
        case .empty: ShowDetailViewConstants.Symbol.starEmpty
        }
    }

    private var valueText: Text {
        guard let rating else { return Text("Not rated") }
        let stars = rating.formatted(.number.precision(.fractionLength(0...ShowDetailViewConstants.ratingFractionDigits)))
        return Text("\(stars) of 5 stars")
    }
}

#Preview {
    @Previewable @State var rating: Double? = 3.5
    StarRatingControl(label: Text("Your rating"), rating: rating) { rating = $0 }
}
