import Foundation
import TVBoxCore
import TVBoxData
import UIKit

/// Pictures for UI tests: saves go nowhere but the image cache, and `-uitest-pictures` gives the group's members one each.
nonisolated struct OfflinePictureBackend: PictureBackend {
    let faults: OfflineFaults

    func save(_ picture: Data, userID: UUID) async throws -> String {
        try await faults.failIfAsked()
        return "\(userID.uuidString)/\(UUID().uuidString).jpg"
    }

    func remove(userID: UUID) async throws {
        try await faults.failIfAsked()
    }
}

/// A drawn sunrise standing in for people's photos, so no real face is in a test or a screenshot.
nonisolated enum OfflinePictures {
    static let base = URL(filePath: "/uitest-pictures")
    private static let seededArgument = "-uitest-pictures"
    private static let chosenArgument = "-uitest-picture"
    private static let width: CGFloat = 600
    private static let height: CGFloat = 800
    private static let middle: CGFloat = 0.5
    private static let sunSize: CGFloat = 200
    private static let sunTop: CGFloat = 300
    private static let hillWidth: CGFloat = 900
    private static let hillTop: CGFloat = 500
    private static let skyTop = UIColor(red: 0.16, green: 0.32, blue: 0.62, alpha: 1)
    private static let skyFoot = UIColor(red: 0.98, green: 0.72, blue: 0.55, alpha: 1)
    private static let sun = UIColor(red: 1, green: 0.93, blue: 0.78, alpha: 1)
    private static let hill = UIColor(red: 0.13, green: 0.24, blue: 0.36, alpha: 1)

    /// Where a member's seeded picture is, when the launch asked for them.
    static func path(of username: String) -> String? {
        ProcessInfo.processInfo.arguments.contains(seededArgument) ? "\(username).jpg" : nil
    }

    /// The photo a UI test chooses, since it can't answer the system's picker.
    static var chosen: Data? {
        ProcessInfo.processInfo.arguments.contains(chosenArgument) ? sunrise : nil
    }

    static var sunrise: Data {
        UIGraphicsImageRenderer(size: CGSize(width: width, height: height)).jpegData(withCompressionQuality: 1) { context in
            let colors = [skyTop.cgColor, skyFoot.cgColor] as CFArray
            if let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil) {
                context.cgContext.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: height), options: [])
            }
            sun.setFill()
            context.cgContext.fillEllipse(in: centred(top: sunTop, width: sunSize, height: sunSize))
            hill.setFill()
            context.cgContext.fillEllipse(in: centred(top: hillTop, width: hillWidth, height: height))
        }
    }

    private static func centred(top: CGFloat, width shape: CGFloat, height: CGFloat) -> CGRect {
        CGRect(x: (width - shape) * middle, y: top, width: shape, height: height)
    }
}
