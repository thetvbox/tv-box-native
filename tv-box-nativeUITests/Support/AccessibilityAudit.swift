import XCTest

enum AccessibilityAudit {
    private static let keyboardSuggestionCell = "TUIPredictionViewCell"

    private static let sectionIndex = "UIIndexBarAccessoryView"
    /// The search field's own ✕, which iOS draws small.
    private static let clearText = "Clear text"

    private static let auditErrorDomain = "com.apple.xcode.xctest.accessibilityAudit"
    private static let auditTimeoutCode = -56

    static let auditedTypes = XCUIAccessibilityAuditType.all.subtracting(.elementDetection)

    /// How many more times a contrast finding is checked, and how long the screen settles before each.
    static let contrastLooks = 2
    static let contrastSettle: TimeInterval = 1

    static func timedOut(_ error: NSError) -> Bool {
        error.domain == auditErrorDomain && error.code == auditTimeoutCode
    }

    @MainActor
    static func isExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        if issue.detailedDescription.contains(keyboardSuggestionCell) { return true }
        if #unavailable(iOS 26), isOlderSystemStyle(issue, in: bars) { return true }
        if issue.auditType == .hitRegion, issue.detailedDescription.contains(sectionIndex) || issue.element?.label == clearText {
            return true
        }
        if let element = issue.element, element.exists, issue.auditType == .dynamicType {
            if !bars.navigation.isEmpty, element.frame.maxY <= bars.navigation.maxY { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        if issue.auditType == .contrast { return isContrastExempt(issue, in: bars) }
        if issue.auditType == .textClipped, let element = issue.element, element.exists {
            if element.frame.maxY > bars.screen.maxY { return true }
            // Text running on under the tab bar is cut by the bar, not by its own frame, as with Dynamic Type above.
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        return issue.auditType == .textClipped && issue.element?.elementType == .searchField
    }

    /// iOS 18's own pickers, bar items, capital section headers, and grey text the audit flags but the app can't restyle.
    @MainActor
    private static func isOlderSystemStyle(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        guard let element = issue.element, element.exists else { return true }
        if issue.auditType == .sufficientElementDescription { return element.elementType == .other && element.label.isEmpty }
        if issue.auditType == .dynamicType, issue.compactDescription.contains(partially) { return true }
        if !bars.navigation.isEmpty, element.frame.minY < bars.navigation.maxY { return true }
        guard issue.auditType == .contrast else { return false }
        return issue.compactDescription.contains(nearly) || element.label == element.label.uppercased()
    }

    private static let partially = "partially"
    private static let nearly = "nearly"

    @MainActor
    private static func isContrastExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        guard let element = issue.element else { return !bars.tab.isEmpty || !bars.keyboard.isEmpty }
        if !element.isEnabled || element.frame.maxY > bars.screen.maxY { return true }
        // Liquid Glass bars fade what scrolls under their edges, so text there is measured against the fade, not the page.
        if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY - SystemBars.scrollEdge { return true }
        if !bars.keyboard.isEmpty, element.frame.maxY > bars.keyboard.minY { return true }
        return !bars.navigation.isEmpty && element.frame.minY < bars.navigation.maxY + SystemBars.scrollEdge
    }
}

extension XCTestCase {
    @MainActor
    func audit(
        _ app: XCUIApplication, skipping skipped: XCUIAccessibilityAuditType = [], under floating: XCUIElement? = nil
    ) throws {
        continueAfterFailure = true
        app.waitForStillness()
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
        let bars = SystemBars(app)
        let types = AccessibilityAudit.auditedTypes.subtracting(skipped)
        var contrast: [AuditFinding] = []
        try performAudit(of: app, for: types, bars: bars) { finding in
            if finding.type == .contrast {
                contrast.append(finding)
            } else {
                self.report(finding, in: app)
            }
        }
        // Contrast is read off the screen, so a finding counts only if it holds on two later looks, once anything easing in has settled.
        contrast.removeAll { MeasuredContrast.passes($0.element) }
        var confirmed = Set(contrast.map(\.key))
        for _ in 0..<AccessibilityAudit.contrastLooks where !confirmed.isEmpty {
            _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: AccessibilityAudit.contrastSettle)
            app.waitForStillness()
            var seen: Set<String> = []
            try performAudit(of: app, for: .contrast, bars: bars) { seen.insert($0.key) }
            confirmed.formIntersection(seen)
        }
        // What scrolls under a floating button is fading out there, as it does under a bar.
        let fade = floating.map { $0.frame.minY - SystemBars.scrollEdge } ?? .infinity
        for finding in contrast where confirmed.contains(finding.key) && !MeasuredContrast.passes(finding.element) {
            if let element = finding.element, element.exists, element.frame.maxY > fade { continue }
            report(finding, in: app)
        }
    }

    @MainActor
    private func performAudit(
        of app: XCUIApplication,
        for types: XCUIAccessibilityAuditType,
        bars: SystemBars,
        found: @escaping (AuditFinding) -> Void
    ) throws {
        let handler: (XCUIAccessibilityAuditIssue) -> Bool = { issue in
            if !AccessibilityAudit.isExempt(issue, in: bars) { found(AuditFinding(issue)) }
            return true
        }
        do {
            try app.performAccessibilityAudit(for: types, handler)
        } catch let error as NSError where AccessibilityAudit.timedOut(error) {
            try app.performAccessibilityAudit(for: types, handler)
        }
    }

    @MainActor
    private func report(_ finding: AuditFinding, in app: XCUIApplication) {
        XCTFail(finding.message)
        attachScreenshots(of: finding.element, in: app)
    }

    @MainActor
    private func attachScreenshots(of element: XCUIElement?, in app: XCUIApplication) {
        var shots = [XCTAttachment(screenshot: app.screenshot())]
        if let element, element.exists { shots.append(XCTAttachment(screenshot: element.screenshot())) }
        for shot in shots {
            shot.lifetime = .keepAlways
            add(shot)
        }
    }
}

struct SystemBars {
    let tab: CGRect
    let navigation: CGRect
    let keyboard: CGRect
    let screen: CGRect

    @MainActor
    init(_ app: XCUIApplication) {
        screen = Self.screen(app)
        tab = Self.tab(app)
        navigation = Self.navigation(app)
        let keys = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero
        // iOS 18 gives the bar of suggested words above the keys a name of its own rather than one around both.
        let input = [Self.inputView, Self.suggestedWords].map { app.otherElements[$0].firstMatch }.first(where: \.exists)
        let typing = keys.isEmpty ? keys : keys.union(input?.frame ?? keys)
        // iOS 26.4 floats the search field just above the keyboard, where it covers the page like the keyboard does.
        let field = app.searchFields.firstMatch
        let floating = !typing.isEmpty && field.exists && field.frame.midY > screen.midY
        keyboard = floating ? typing.union(field.frame) : typing
    }

    private static let inputView = "inputView"
    private static let suggestedWords = "SystemInputAssistantView"
    /// How far a bar's scroll edge effect reaches into the page beside it.
    static let scrollEdge: CGFloat = 44
    /// The strip at the screen's foot that the home indicator's gestures own.
    static let homeIndicator: CGFloat = 34

    // Each read on its own too, since every look at the screen takes time and a scroll needs only one or two.
    @MainActor
    static func screen(_ app: XCUIApplication) -> CGRect { app.windows.firstMatch.frame }

    @MainActor
    static func tab(_ app: XCUIApplication) -> CGRect {
        let bar = app.tabBars.firstMatch
        return bar.exists && bar.isHittable ? bar.frame : .zero
    }

    /// The last bar, which is the front sheet's when one covers the page.
    @MainActor
    static func navigation(_ app: XCUIApplication) -> CGRect {
        app.navigationBars.allElementsBoundByIndex.last(where: \.isHittable)?.frame ?? .zero
    }
}

struct AuditFinding {
    let type: XCUIAccessibilityAuditType
    let element: XCUIElement?
    let message: String
    let key: String

    @MainActor
    init(_ issue: XCUIAccessibilityAuditIssue) {
        type = issue.auditType
        element = issue.element
        let described = issue.element.map {
            "\($0.elementType.rawValue) '\($0.label)' id '\($0.identifier)' frame \($0.frame)"
        } ?? "no element"
        message = "\(issue.auditType.rawValue): \(issue.compactDescription) - \(issue.detailedDescription) [\(described)]"
        key = "\(issue.auditType.rawValue)|\(issue.compactDescription)|\(issue.element?.label ?? "")|\(issue.element?.identifier ?? "")"
    }
}
