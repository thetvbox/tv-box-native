import Testing
import TVBoxCore

struct PeekingRowTests {
    @Test(arguments: [343.0, 375, 382, 402, 420, 640, 1024])
    func aCardIsAlwaysCutOffAtTheEndWhateverTheWidth(width: Double) {
        let card = PeekingRow.cardWidth(near: 112, in: width, spacing: 12)
        let shown = (width - card * 0.4) / (card + 12)
        #expect(abs(shown - shown.rounded()) < 0.001, "whole cards, then part of one")
        #expect((90...140).contains(card))
    }

    @Test func aRowNotYetMeasuredOrNarrowerThanACardKeepsTheIdealWidth() {
        #expect(PeekingRow.cardWidth(near: 112, in: 0, spacing: 12) == 112)
        #expect(PeekingRow.cardWidth(near: 240, in: 200, spacing: 12) == 240)
    }
}
