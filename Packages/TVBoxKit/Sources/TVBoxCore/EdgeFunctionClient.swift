import Foundation
import Supabase

/// Invokes Supabase Edge Functions and maps HTTP failures to `BackendError.server`.
public nonisolated struct EdgeFunctionClient: Sendable {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func invoke<Response: Decodable & Sendable>(_ name: String, body: some Encodable) async throws -> Response {
        do {
            return try await client.functions.invoke(name, options: FunctionInvokeOptions(body: body))
        } catch FunctionsError.httpError(_, let data) {
            throw BackendError.server(Self.errorMessage(from: data))
        }
    }

    private static func errorMessage(from data: Data) -> String {
        (try? JSONDecoder().decode(FunctionErrorBody.self, from: data).error)
            ?? String(localized: "Something went wrong. Try again.", bundle: .module)
    }
}

private nonisolated struct FunctionErrorBody: Decodable {
    let error: String
}
