import Foundation
import Supabase
import TVBoxCore

/// Files a problem the member reports and says where it was filed.
public nonisolated protocol ProblemReportBackend: Sendable {
    func send(_ report: ProblemReport) async throws -> URL
}

/// Files the report as a GitHub issue through the `report-bug` Edge Function, which holds the token.
public nonisolated final class SupabaseProblemReportBackend: ProblemReportBackend {
    private let edgeFunctions: EdgeFunctionClient

    public init(client: SupabaseClient) {
        edgeFunctions = EdgeFunctionClient(client: client)
    }

    public func send(_ report: ProblemReport) async throws -> URL {
        let issue: FiledIssue = try await edgeFunctions.invoke(SupabaseSchema.EdgeFunction.reportBug, body: report)
        return issue.url
    }
}

/// Files nothing, answering with a sample issue, so UI tests and previews run offline.
public nonisolated final class OfflineProblemReportBackend: ProblemReportBackend {
    private let faults: OfflineFaults

    public init(faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
    }

    public func send(_ report: ProblemReport) async throws -> URL {
        try await faults.failIfAsked()
        guard let url = AuthConstants.offlineIssueURL else { throw URLError(.badURL) }
        return url
    }
}
