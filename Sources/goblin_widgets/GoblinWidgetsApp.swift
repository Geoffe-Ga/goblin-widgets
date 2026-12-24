import SwiftUI

// watchOS entry point: shows "Hello from goblin-widgets!"
// @main only applies on watchOS: the macOS host build that `swift test`
// performs links SwiftPM's test runner executable, and a second entry
// point would collide with the runner's own `main` symbol.
#if os(watchOS)
@main
#endif
struct GoblinWidgetsApp: App {
    @SceneBuilder var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
