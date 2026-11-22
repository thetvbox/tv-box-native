import Foundation
import Observation

/// Reporting a problem from Settings or a shake: a title and what happened, sent with the app's version and the device.
@MainActor
@Observable
public final class ProblemReportModel {
    public var title = ""
    public var details = ""
    public private(set) var isSending = false
    public private(set) var filedIssue: URL?
    public private(set) var errorMessage: String?

    @ObservationIgnored private let backend: any ProblemReportBackend
    @ObservationIgnored private let username: String
    @ObservationIgnored private let appVersion: String
    @ObservationIgnored private let device: String

    public init(backend: any ProblemReportBackend, username: String, appVersion: String, device: String) {
        self.backend = backend
        self.username = username
        self.appVersion = appVersion
        self.device = device
    }

    /// True once both a title and what happened are written.
    public var canSend: Bool {
        !trimmed(title).isEmpty && !trimmed(details).isEmpty && !isSending
    }

    /// Sends the report, keeping what was written if it doesn't go through.
    public func send() async {
        guard canSend else { return }
        isSending = true
        errorMessage = nil
        defer { isSending = false }
        let report = ProblemReport(
            title: String(trimmed(title).prefix(AuthConstants.reportTitleLimit)),
            description: String(trimmed(details).prefix(AuthConstants.reportDescriptionLimit)),
            username: username,
            page: AuthConstants.reportPage,
            appVersion: appVersion,
            userAgent: device
        )
        do {
            filedIssue = try await backend.send(report)
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
        }
    }

    public func dismissError() {
        errorMessage = nil
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
