import Foundation
import Supabase

/// Registers the phone through `register_apns_device`, which also takes a shared phone over from its last owner.
public nonisolated final class SupabasePushDeviceBackend: PushDeviceBackend {
    private typealias Schema = NotificationsConstants.Schema
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func register(token: String, environment: PushEnvironment) async throws {
        try await client
            .rpc(Schema.registerDevice, params: [Schema.tokenParam: token, Schema.environmentParam: environment.rawValue])
            .execute()
    }

    public func unregister(token: String) async throws {
        try await client.from(Schema.devicesTable)
            .delete(returning: .minimal)
            .eq(Schema.token, value: token)
            .execute()
    }
}
