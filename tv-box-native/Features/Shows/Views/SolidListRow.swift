import SwiftUI

extension View {
    /// Gives a row in a see-through glass sheet its own opaque fill, so quieter text keeps its contrast whatever shows through.
    func solidListRow() -> some View {
        listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
    }
}
