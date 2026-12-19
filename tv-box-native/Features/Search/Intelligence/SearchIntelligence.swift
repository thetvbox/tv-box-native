import Foundation
import TVBoxSearch

/// What Apple Intelligence brings to Search; both stay nil where the device doesn't have it, and Search works without them.
struct SearchIntelligence {
    var interpreter: (any SearchInterpreter)?
    var writer: (any PickReasonWriter)?
}
