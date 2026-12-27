import Foundation
import Observation

/// The one place that asks someone looking around to sign in, holding what they tapped until they have an account.
@MainActor
@Observable
public final class AccountGate {
    /// The show someone wanted to keep track of, and what they did to it.
    public struct Request: Equatable, Sendable {
        public let show: ShowRef
        public let action: AccountAction

        public init(show: ShowRef, action: AccountAction) {
            self.show = show
            self.action = action
        }
    }

    public private(set) var request: Request?
    /// Whether the sign-in sheet is up.
    public private(set) var isAsking = false
    /// True from when someone signs in until they're next looking around, so sheets close and the page they leave takes no more taps.
    public private(set) var isLeaving = false
    /// The pages that can put up the sheet, the one on top last.
    private var pages: [UUID] = []
    /// Whether the sign-in sheet is still on screen, as it is for a moment after it's put away.
    private var isSheetUp = false

    public init() {}

    /// Asks for an account to do something to a show.
    public func ask(_ action: AccountAction, for show: ShowRef) {
        request = Request(show: show, action: action)
        isAsking = true
    }

    /// Asks for an account for its own sake, from a page that's about one.
    public func ask() {
        request = nil
        isAsking = true
    }

    /// Puts the sheet away and forgets what was tapped, as closing it without signing in does.
    public func cancel() {
        isAsking = false
        request = nil
    }

    /// Closes every sheet over the page someone signed in from, holding what they tapped; iOS 18 stops taking taps if they go together.
    public func leave() async {
        isLeaving = true
        isAsking = false
        for _ in 0..<DataLimits.sheetClosingChecks where isSheetUp || pages.count > 1 {
            try? await Task.sleep(for: DataLimits.sheetClosingCheck)
        }
    }

    /// Takes taps again, for someone back to looking around.
    public func returned() {
        isLeaving = false
    }

    /// Hands over what was tapped on a show, once.
    public func take(for showID: Int) -> AccountAction? {
        guard let request, request.show.id == showID else { return nil }
        self.request = nil
        return request.action
    }

    /// Whether a page is the one on top, which the sheet goes over.
    public func asks(over page: UUID) -> Bool {
        isAsking && pages.last == page
    }

    public func opened(_ page: UUID) {
        pages.append(page)
    }

    public func closed(_ page: UUID) {
        pages.removeAll { $0 == page }
    }

    public func sheetAppeared() {
        isSheetUp = true
    }

    public func sheetDisappeared() {
        isSheetUp = false
    }
}
