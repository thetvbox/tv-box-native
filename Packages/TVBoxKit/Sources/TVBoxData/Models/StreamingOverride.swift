import Foundation

/// The group's manual correction of where a show streams.
public nonisolated struct StreamingOverride: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let showID: Int
    public let providerID: Int?
    public let providerName: String
    public let providerLogoPath: String?
    public let updatedBy: UUID?
    public let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case showID = "show_id"
        case providerID = "provider_id"
        case providerName = "provider_name"
        case providerLogoPath = "provider_logo_path"
        case updatedBy = "updated_by"
        case updatedAt = "updated_at"
    }
}
