import Foundation

/// The names services go by today, for showing; TMDB still carries a few older ones ("Apple TV+", "Max").
public nonisolated enum ServiceName {
    private static let current = [
        "Apple TV+": "Apple TV",
        "Apple TV Plus": "Apple TV",
        "Max": "HBO Max",
        "Amazon Prime Video": "Prime Video",
        "Disney Plus": "Disney+",
        "Paramount Plus": "Paramount+"
    ]

    /// The service's current name, or the name as given when it hasn't changed.
    public static func display(_ name: String) -> String {
        current[name] ?? name
    }
}
