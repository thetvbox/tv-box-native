import SwiftUI

@main
struct TVBoxApp: App {
    private let environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView(environment: environment)
        }
    }
}
