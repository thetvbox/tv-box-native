import Foundation
import OSLog
import Supabase

/// Listens on Supabase Realtime to every insert, update, and delete in the tables the group feed is built from.
public nonisolated final class SupabaseGroupChangesBackend: GroupChangesBackend {
    private static let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func changes() -> AsyncStream<Void> {
        let channel = client.channel(DataSchema.Realtime.groupChannel + UUID().uuidString)
        let tables = DataSchema.Realtime.groupTables.map { table in
            channel.postgresChange(AnyAction.self, schema: DataSchema.Realtime.schema, table: table)
        }
        let signals = ChangeSignals.merge(tables)
        let (stream, continuation) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let listening = Task { [client] in
            do {
                try await channel.subscribeWithError()
                for await signal in signals { continuation.yield(signal) }
            } catch is CancellationError {
                // Leaving Activity or the app stopped listening before the channel joined.
            } catch {
                Self.logger.error("Realtime subscribe failed: \(error.localizedDescription, privacy: .public)")
            }
            await client.removeChannel(channel)
            continuation.finish()
        }
        continuation.onTermination = { _ in listening.cancel() }
        return stream
    }
}
