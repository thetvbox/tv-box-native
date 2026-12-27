import Foundation

/// The member's own correction of where a show streams.
public nonisolated struct StreamingOverride: Codable, Equatable, Sendable {
    public let showID: Int
    public let providerID: Int?
    public let providerName: String
    public let providerLogoPath: String?

    enum CodingKeys: String, CodingKey {
        case showID = "show_id"
        case providerID = "provider_id"
        case providerName = "provider_name"
        case providerLogoPath = "provider_logo_path"
    }
}
