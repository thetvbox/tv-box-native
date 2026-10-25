import Foundation

public nonisolated extension Data {
    init?(base64URLEncoded string: String) {
        var base64 = string.replacing("-", with: "+").replacing("_", with: "/")
        let remainder = base64.count % CoreConstants.base64BlockLength
        if remainder > 0 { base64 += String(repeating: "=", count: CoreConstants.base64BlockLength - remainder) }
        self.init(base64Encoded: base64)
    }

    var base64URLEncodedString: String {
        base64EncodedString().replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    }
}
