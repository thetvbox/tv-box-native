import SwiftUI
import WidgetKit

/// TV Box's widgets and controls: Continue Watching on the Home Screen and Lock Screen, and Log Up Next in Control Center.
@main
struct TVBoxWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ContinueWatchingWidget()
        LogUpNextControl()
    }
}
