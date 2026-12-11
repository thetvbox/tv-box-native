import Foundation
import Synchronization
import Testing
@testable import TVBoxAuth
import TVBoxTestSupport

@MainActor
struct ProblemReportModelTests {
    private func makeModel(_ backend: RecordingReportBackend) -> ProblemReportModel {
        ProblemReportModel(backend: backend, username: "jordan", appVersion: "1.0", device: "iOS 27.2 · iPhone")
    }

    @Test func sendingNeedsATitleAndWhatHappened() async {
        let backend = RecordingReportBackend()
        let model = makeModel(backend)
        #expect(!model.canSend)
        model.title = "  "
        model.details = "It crashed"
        #expect(!model.canSend)
        model.title = "Crash"

        #expect(model.canSend)
        await model.send()
        #expect(backend.reports.count == 1)
    }

    @Test func aSentReportCarriesTheAppAndDeviceAndLinksTheIssue() async throws {
        let backend = RecordingReportBackend()
        let model = makeModel(backend)
        model.title = " Crash on Search "
        model.details = String(repeating: "x", count: AuthConstants.reportDescriptionLimit + 5)

        await model.send()

        let report = try #require(backend.reports.first)
        #expect(report.title == "Crash on Search")
        #expect(report.description.count == AuthConstants.reportDescriptionLimit)
        #expect(report.username == "jordan")
        #expect(report.appVersion == "1.0")
        #expect(report.userAgent == "iOS 27.2 · iPhone")
        #expect(report.page == AuthConstants.reportPage)
        #expect(model.filedIssue == RecordingReportBackend.issue)
        #expect(!model.isSending)
        #expect(model.errorMessage == nil)
    }

    @Test func aFailedReportKeepsWhatWasWrittenAndSaysWhy() async {
        let backend = RecordingReportBackend(fails: true)
        let model = makeModel(backend)
        model.title = "Crash"
        model.details = "It crashed"

        await model.send()

        #expect(model.filedIssue == nil)
        #expect(model.errorMessage != nil)
        #expect(model.title == "Crash")
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func theOfflineBackendAnswersWithASampleIssue() async throws {
        let url = try await OfflineProblemReportBackend().send(
            ProblemReport(title: "t", description: "d", username: "u", page: "p", appVersion: "1", userAgent: "a")
        )
        #expect(url == AuthConstants.offlineIssueURL)
    }

    @Test func theEdgeFunctionFilesTheReportAndAnswersWithItsIssue() async throws {
        let server = StubServer { _ in .json(#"{"url":"https://github.com/thetvbox/thetvbox.github.io/issues/9","number":9}"#) }
        let backend = SupabaseProblemReportBackend(client: server.makeClient())

        let url = try await backend.send(
            ProblemReport(
                title: "Crash", description: "It crashed", username: "jordan", page: "iOS app", appVersion: "1.0", userAgent: "iPhone"
            )
        )

        #expect(url.absoluteString.hasSuffix("/issues/9"))
        let request = try #require(server.requests.first)
        #expect(request.path.hasSuffix("/functions/v1/report-bug"))
        #expect(request.body.contains(#""title":"Crash""#))
        #expect(request.body.contains(#""appVersion":"1.0""#))
    }
}

private final class RecordingReportBackend: ProblemReportBackend {
    static let issue = URL(string: "https://github.com/thetvbox/thetvbox.github.io/issues/7")
    private let sent = Mutex<[ProblemReport]>([])
    private let fails: Bool

    init(fails: Bool = false) {
        self.fails = fails
    }

    var reports: [ProblemReport] {
        sent.withLock { $0 }
    }

    func send(_ report: ProblemReport) async throws -> URL {
        if fails { throw URLError(.notConnectedToInternet) }
        sent.withLock { $0.append(report) }
        guard let issue = Self.issue else { throw URLError(.badURL) }
        return issue
    }
}
