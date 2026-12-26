import Vision
import XCTest

/// Finds words on screen that end in "…" though the app never wrote them so, by reading the screenshot as a person would.
enum CutOffText {
    private static let ellipsis = "…"
    private static let dots = "..."
    /// Letters before the "…" that must match for the app's own words, such as "On a Date…", to count as written that way.
    private static let ownLetters = 4
    /// Where the status bar starts, counted up from the bottom: a page blurs away behind it, and its signal bars read as dots.
    private static let statusBar: CGFloat = 0.95

    /// The cut-off lines in a screenshot, leaving out those the app wrote with a "…" of its own, found in its accessibility tree.
    @MainActor
    static func lines(in shot: XCUIScreenshot, written tree: String) throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0
        guard let image = shot.image.cgImage else { return [] }
        try VNImageRequestHandler(cgImage: image).perform([request])
        let words = tree.replacingOccurrences(of: dots, with: ellipsis)
        let below = (request.results ?? []).filter { $0.boundingBox.midY < statusBar }
        return below.compactMap { $0.topCandidates(1).first?.string }.filter { line in
            let read = line.replacingOccurrences(of: dots, with: ellipsis)
            // Without a letter before it, the "…" is a More button's three dots.
            guard let cut = read.range(of: ellipsis), read[..<cut.lowerBound].contains(where: \.isLetter) else { return false }
            return !words.contains(read[..<cut.lowerBound].suffix(ownLetters) + ellipsis)
        }
    }
}

extension XCTestCase {
    /// Fails for every line of text on screen that's cut short with a "…".
    @MainActor
    func assertNothingCutOff(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) throws {
        app.waitForStillness()
        let shot = app.screenshot()
        let cut = try CutOffText.lines(in: shot, written: app.debugDescription)
        guard !cut.isEmpty else { return }
        let screen = XCTAttachment(screenshot: shot)
        screen.lifetime = .keepAlways
        add(screen)
        XCTFail("Cut off: \(cut.joined(separator: " | "))", file: file, line: line)
    }
}
