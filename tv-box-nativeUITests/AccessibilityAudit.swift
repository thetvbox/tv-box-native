import XCTest

/// Apple's accessibility audit with the app's exemptions, keeping a screenshot of every audited screen for the light and dark review.
enum AccessibilityAudit {
    /// The system keyboard's suggestion bar cell, which the audit reports as an app element.
    private static let keyboardSuggestionCell = "TUIPredictionViewCell"

    /// The system section index of a list, as in Contacts, whose narrow strip the audit calls too small to hit.
    private static let sectionIndex = "UIIndexBarAccessoryView"

    /// The error domain and code of an audit that ran out of time on a busy simulator, which says nothing about the screen.
    private static let auditErrorDomain = "com.apple.xcode.xctest.accessibilityAudit"
    private static let auditTimeoutCode = -56

    /// Every audit type except element detection.
    static let auditedTypes = XCUIAccessibilityAuditType.all.subtracting(.elementDetection)

    /// Whether the audit stopped because it ran out of time; the audit runs once more when it does.
    static func timedOut(_ error: NSError) -> Bool {
        error.domain == auditErrorDomain && error.code == auditTimeoutCode
    }

    /// Exempt: disabled text or text under a bar or the keyboard (contrast), system parts, bar text (Dynamic Type), search field clipping.
    @MainActor
    static func isExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        if issue.detailedDescription.contains(keyboardSuggestionCell) { return true }
        if issue.auditType == .hitRegion, issue.detailedDescription.contains(sectionIndex) { return true }
        if let element = issue.element, element.exists, issue.auditType == .dynamicType {
            if !bars.navigation.isEmpty, element.frame.maxY <= bars.navigation.maxY { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        if issue.auditType == .contrast { return isContrastExempt(issue, in: bars) }
        return issue.auditType == .textClipped && issue.element?.elementType == .searchField
    }

    /// Exempt from contrast: disabled text, and text under a bar or the keyboard, which the system draws over whatever scrolls beneath.
    @MainActor
    private static func isContrastExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        guard let element = issue.element else { return !bars.tab.isEmpty || !bars.keyboard.isEmpty }
        if !element.isEnabled { return true }
        if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        if !bars.keyboard.isEmpty, element.frame.maxY > bars.keyboard.minY { return true }
        return !bars.navigation.isEmpty && element.frame.minY < bars.navigation.maxY
    }
}

extension XCTestCase {
    /// Keeps a screenshot of the audited screen for the light and dark review, and reports each issue with the element it concerns.
    @MainActor
    func audit(_ app: XCUIApplication, skipping skipped: XCUIAccessibilityAuditType = []) throws {
        continueAfterFailure = true
        // A busy simulator can still be fading in glass or settling a scroll; measuring then reports contrast that isn't there.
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
        guard !contrast.isEmpty else { return }
        // Glass can catch the light differently between captures on a busy simulator; a real contrast problem shows in both audits.
        app.waitForStillness()
        var confirmed: Set<String> = []
        try performAudit(of: app, for: .contrast, bars: bars) { confirmed.insert($0.key) }
        for finding in contrast where confirmed.contains(finding.key) {
            report(finding, in: app)
        }
    }

    /// Runs the audit, once more if it runs out of time, handing each issue that isn't exempt to `found`.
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

    /// Keeps a picture of the flagged element and the whole screen, so a failure shows what the audit measured.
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

/// Where the system bars sit when an audit starts, or empty when one isn't showing; the tab bar includes the Up Next bar above it.
struct SystemBars {
    let tab: CGRect
    let navigation: CGRect
    let keyboard: CGRect

    @MainActor
    init(_ app: XCUIApplication) {
        let tabBar = Self.frame(of: app.tabBars.firstMatch)
        let upNext = Self.frame(of: app.buttons[AccessibilityID.Home.upNext])
        tab = tabBar.isEmpty || upNext.isEmpty ? tabBar : tabBar.union(upNext)
        navigation = Self.frame(of: app.navigationBars.firstMatch)
        let keys = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero
        // The keyboard's glass panel starts above its keys, where the system's input view begins.
        let input = app.otherElements[Self.inputView]
        keyboard = keys.isEmpty || !input.exists ? keys : keys.union(input.frame)
    }

    /// The system's identifier for the view that hosts the keyboard.
    private static let inputView = "inputView"

    @MainActor
    private static func frame(of element: XCUIElement) -> CGRect {
        element.exists && element.isHittable ? element.frame : .zero
    }
}

/// One audit issue, read while the audit runs: what kind it is, the element it concerns, and how to report it.
struct AuditFinding {
    let type: XCUIAccessibilityAuditType
    let element: XCUIElement?
    let message: String
    /// The same element's same kind of issue in a second audit has the same key.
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
