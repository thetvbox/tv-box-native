import SwiftUI

public extension View {
    /// Pull to refresh, in a task of its own, since iOS 18 cancels the system's as soon as the page redraws.
    func pullToRefresh(_ refresh: @escaping @MainActor () async -> Void) -> some View {
        refreshable { await Task { await refresh() }.value }
    }
}
