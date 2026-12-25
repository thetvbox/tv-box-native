import Foundation
import os
import Supabase

/// Pictures in the `avatars` bucket, in a folder only the member can write to, with `users.avatar_path` naming the current one.
public nonisolated final class SupabasePictureBackend: PictureBackend {
    private let client: SupabaseClient
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.imageCategory)

    public init(client: SupabaseClient) {
        self.client = client
    }

    /// Each picture gets a name of its own, so nobody's phone goes on showing the last one from its cache.
    public func save(_ picture: Data, userID: UUID) async throws -> String {
        let folder = Self.folder(of: userID)
        let path = "\(folder)/\(UUID().uuidString.lowercased()).\(DataSchema.Pictures.fileExtension)"
        let options = FileOptions(cacheControl: DataSchema.Pictures.cacheSeconds, contentType: DataSchema.Pictures.contentType)
        try await files.upload(path, data: picture, options: options)
        do {
            try await point(userID, to: path)
        } catch {
            await discard([path])
            throw error
        }
        await clear(folder, keeping: path)
        return path
    }

    public func remove(userID: UUID) async throws {
        try await point(userID, to: nil)
        await clear(Self.folder(of: userID), keeping: nil)
    }

    private var files: StorageFileApi {
        client.storage.from(DataSchema.Pictures.bucket)
    }

    /// The database writes IDs in lowercase, and compares the folder with them.
    private static func folder(of userID: UUID) -> String {
        userID.uuidString.lowercased()
    }

    /// Treats an update that touched no row as a failed save.
    private func point(_ userID: UUID, to path: String?) async throws {
        let updated: [PicturedRow] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.users)
                .update([DataSchema.Column.avatarPath: path.map(AnyJSON.string) ?? .null])
                .eq(DataSchema.Column.id, value: userID)
                .select(DataSchema.Column.id)
        )
        if updated.isEmpty { throw DataError.unreadableResponse }
    }

    /// Deletes every picture in the member's folder but the current one.
    private func clear(_ folder: String, keeping kept: String?) async {
        let found = (try? await files.list(path: folder)) ?? []
        await discard(found.map { "\(folder)/\($0.name)" }.filter { $0 != kept })
    }

    /// Deletes pictures nothing points to; one left behind does no harm, so a failure is only noted.
    private func discard(_ paths: [String]) async {
        guard !paths.isEmpty else { return }
        do {
            _ = try await files.remove(paths: paths)
        } catch {
            logger.error("Old pictures weren't deleted: \(error.localizedDescription, privacy: .public)")
        }
    }
}

private nonisolated struct PicturedRow: Decodable, Sendable {
    let id: UUID
}
