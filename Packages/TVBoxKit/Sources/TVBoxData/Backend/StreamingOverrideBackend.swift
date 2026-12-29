import Foundation

/// Reads and writes the member's own choices of where shows stream.
public nonisolated protocol StreamingOverrideBackend: Sendable {
    func fetch(showID: Int) async throws -> StreamingOverride?
    /// Every show the member has chosen a service for, by show.
    func fetchChoices() async throws -> [Int: StreamingOverride]
    func set(showID: Int, provider: ProviderChoice, memberID: UUID) async throws -> StreamingOverride
    func clear(showID: Int) async throws
}

/// A streaming provider picked as the answer for a show.
public nonisolated struct ProviderChoice: Equatable, Sendable {
    public let id: Int?
    public let name: String
    public let logoPath: String?

    public init(id: Int?, name: String, logoPath: String?) {
        self.id = id
        self.name = name
        self.logoPath = logoPath
    }
}
