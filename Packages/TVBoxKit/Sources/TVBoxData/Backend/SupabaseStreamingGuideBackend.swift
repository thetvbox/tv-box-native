import Foundation
import Supabase
import TVBoxCore

/// Asks the streaming-guide Edge Function, which keeps the Streaming Availability API's key and a daily cache on the server.
public nonisolated struct SupabaseStreamingGuideBackend: StreamingGuideBackend {
    private let functions: EdgeFunctionClient

    public init(client: SupabaseClient) {
        functions = EdgeFunctionClient(client: client)
    }

    public func charts(region: String) async throws -> [ServiceChart] {
        let answer: ChartsAnswer = try await functions.invoke(
            DataSchema.EdgeFunction.streamingGuide,
            body: GuideRequest(action: DataSchema.EdgeFunction.chartsAction, region: region, showID: nil)
        )
        return answer.charts
    }

    public func links(showID: Int, region: String) async throws -> [WatchLink] {
        let answer: LinksAnswer = try await functions.invoke(
            DataSchema.EdgeFunction.streamingGuide,
            body: GuideRequest(action: DataSchema.EdgeFunction.linksAction, region: region, showID: showID)
        )
        return answer.links
    }
}

private nonisolated struct GuideRequest: Encodable, Sendable {
    let action: String
    let region: String
    let showID: Int?
}

private nonisolated struct ChartsAnswer: Decodable, Sendable {
    let charts: [ServiceChart]
}

private nonisolated struct LinksAnswer: Decodable, Sendable {
    let links: [WatchLink]
}
