import GoblinCore
import SwiftUI

@main
struct GoblinWidgetsApp: App {
  @State private var home = Home()

  var body: some Scene {
    WindowGroup {
      HomeScreen(home: home)
        .onOpenURL { home.open($0) }
    }
  }
}
