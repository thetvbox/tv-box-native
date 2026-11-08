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

    /// Exempt: disabled or bottom-bar text (contrast), keyboard and section index parts, bar text (Dynamic Type), search field clipping.
    @MainActor
    static func isExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        if issue.detailedDescription.contains(keyboardSuggestionCell) { return true }
        if issue.auditType == .hitRegion, issue.detailedDescription.contains(sectionIndex) { return true }
        if let element = issue.element, element.exists, issue.auditType == .dynamicType {
            if !bars.navigation.isEmpty, element.frame.maxY <= bars.navigation.maxY { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        if issue.auditType == .contrast {
            guard let element = issue.element else { return !bars.tab.isEmpty || !bars.keyboard.isEmpty }
            if !element.isEnabled { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        return issue.auditType == .textClipped && issue.element?.elementType == .searchField
    }
}

extension XCTestCase {
    /// Keeps a screenshot of the audited screen for the light and dark review, and reports each issue with the element it concerns.
    @MainActor
    func audit(_ app: XCUIApplication, skipping skipped: XCUIAccessibilityAuditType = []) throws {
        continueAfterFailure = true
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
        let bars = SystemBars(app)
        let types = AccessibilityAudit.auditedTypes.subtracting(skipped)
        do {
            try performAudit(of: app, for: types, bars: bars)
        } catch let error as NSError where AccessibilityAudit.timedOut(error) {
            try performAudit(of: app, for: types, bars: bars)
        }
    }

    @MainActor
    private func performAudit(of app: XCUIApplication, for types: XCUIAccessibilityAuditType, bars: SystemBars) throws {
        try app.performAccessibilityAudit(for: types) { issue in
            if AccessibilityAudit.isExempt(issue, in: bars) { return true }
            let element = issue.element.map {
                "\($0.elementType.rawValue) '\($0.label)' id '\($0.identifier)' frame \($0.frame)"
            } ?? "no element"
            XCTFail("\(issue.auditType.rawValue): \(issue.compactDescription) - \(issue.detailedDescription) [\(element)]")
            self.attachScreenshots(of: issue, in: app)
            return true
        }
    }

    /// Keeps a picture of the flagged element and the whole screen, so a failure shows what the audit measured.
    @MainActor
    private func attachScreenshots(of issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) {
        var shots = [XCTAttachment(screenshot: app.screenshot())]
        if let element = issue.element, element.exists { shots.append(XCTAttachment(screenshot: element.screenshot())) }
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
        keyboard = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero
    }

    @MainActor
    private static func frame(of element: XCUIElement) -> CGRect {
        element.exists && element.isHittable ? element.frame : .zero
    }
}
