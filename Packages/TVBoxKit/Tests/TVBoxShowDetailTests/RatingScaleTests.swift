import Testing
import TVBoxShowDetail

struct RatingScaleTests {
    private static let touches: [(fraction: Double, rating: Double)] = [
        (0.0, 0.5), (0.01, 0.5), (0.1, 0.5), (0.11, 1.0), (0.5, 2.5), (0.69, 3.5), (1.0, 5.0), (1.4, 5.0), (-0.3, 0.5)
    ]
    private static let threeAndAHalf = 3.5
    private static let three = 3.0
    private static let half = 0.5
    private static let maximum = 5.0
    private static let lastStar = 4
    private static let fourthStar = 3
    private static let thirdStar = 2

    @Test(arguments: touches)
    func aTouchRoundsUpToTheNextHalfStar(touch: (fraction: Double, rating: Double)) {
        #expect(RatingScale.rating(atFraction: touch.fraction) == touch.rating)
    }

    @Test
    func voiceOverStepsByHalfStarsAndClearsBelowHalf() {
        #expect(RatingScale.adjusted(nil, up: true) == Self.half)
        #expect(RatingScale.adjusted(Self.three, up: true) == Self.threeAndAHalf)
        #expect(RatingScale.adjusted(Self.maximum, up: true) == Self.maximum)
        #expect(RatingScale.adjusted(1, up: false) == Self.half)
        #expect(RatingScale.adjusted(Self.half, up: false) == nil)
        #expect(RatingScale.adjusted(nil, up: false) == nil)
    }

    @Test
    func eachStarIsFullHalfOrEmpty() {
        #expect(RatingScale.starCount == Int(Self.maximum))
        #expect(RatingScale.fill(ofStar: 0, for: Self.threeAndAHalf) == .full)
        #expect(RatingScale.fill(ofStar: Self.thirdStar, for: Self.threeAndAHalf) == .full)
        #expect(RatingScale.fill(ofStar: Self.fourthStar, for: Self.threeAndAHalf) == .half)
        #expect(RatingScale.fill(ofStar: Self.lastStar, for: Self.threeAndAHalf) == .empty)
        #expect(RatingScale.fill(ofStar: 0, for: nil) == .empty)
    }
}
