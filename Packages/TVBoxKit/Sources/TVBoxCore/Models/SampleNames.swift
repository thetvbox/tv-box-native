import Foundation

/// The offline app's names, made as long as real ones get when a UI test asks, to check that nothing on screen is cut off.
public nonisolated enum SampleNames {
    static let longArgument = "-uitest-long-names"
    private static let longPerson = "-Alexandria"
    private static let longUsername = "_watches_everything"
    private static let longList = " with the Whole Family"
    private static let longShow = ": The Rings of Power"
    private static let longEpisode = " and the Night That Changed Everything"

    /// True when the app was launched with long names.
    public static let areLong = ProcessInfo.processInfo.arguments.contains(longArgument)

    public static func person(_ name: String, long: Bool = areLong) -> String { long ? name + longPerson : name }

    public static func username(_ name: String, long: Bool = areLong) -> String { long ? name + longUsername : name }

    public static func list(_ name: String, long: Bool = areLong) -> String { long ? name + longList : name }

    public static func show(_ name: String, long: Bool = areLong) -> String { long ? name + longShow : name }

    /// A catalog in TMDB's JSON with each show and episode in it given its long name.
    public static func catalog(_ json: Data, long: Bool = areLong) -> Data {
        guard long, let fixture = try? JSONSerialization.jsonObject(with: json) else { return json }
        return (try? JSONSerialization.data(withJSONObject: lengthened(fixture))) ?? json
    }

    private static func lengthened(_ value: Any) -> Any {
        if let list = value as? [Any] { return list.map(lengthened) }
        guard var fields = value as? [String: Any] else { return value }
        fields = fields.mapValues(lengthened)
        guard let name = fields["name"] as? String else { return fields }
        if fields["episode_number"] != nil {
            fields["name"] = name + longEpisode
        } else if fields.keys.contains("first_air_date") {
            fields["name"] = show(name, long: true)
        }
        return fields
    }
}
