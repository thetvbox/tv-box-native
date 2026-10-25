import Foundation
import Supabase

/// Builds Supabase clients from the app's configuration.
public nonisolated struct SupabaseClientFactory: Sendable {
    private let url: URL
    private let key: String
    private let session: URLSession

    public init(url: URL, key: String, session: URLSession = .shared) {
        self.url = url
        self.key = key
        self.session = session
    }

    public func makeClient() -> SupabaseClient {
        SupabaseClient(supabaseURL: url, supabaseKey: key, options: SupabaseClientOptions(global: .init(session: session)))
    }

    /// A client with in-memory session storage, used to verify a second account.
    public func makeEphemeralClient() -> SupabaseClient {
        SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: SupabaseClientOptions(auth: .init(storage: InMemoryAuthStorage()), global: .init(session: session))
        )
    }
}
