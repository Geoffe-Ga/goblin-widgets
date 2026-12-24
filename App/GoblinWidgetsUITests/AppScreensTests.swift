import XCTest

/// Opens the app the way a tap on each widget does, and keeps a picture of what comes up.
@MainActor
final class AppScreensTests: XCTestCase {
  func testEveryGoblinOffersToConnect() throws {
    let app = XCUIApplication()
    app.launch()
    let goblins = [
      "macro": "Macro", "iron": "Iron", "habit": "Habit", "mood": "Mood", "gumption": "Gumption",
      "freedom": "Freedom", "shoppin": "Shoppin’", "wavelength": "Wavelength",
    ]
    for (id, name) in goblins.sorted(by: { $0.key < $1.key }) {
      app.open(try XCTUnwrap(URL(string: "goblinwidgets://goblin/\(id)")))
      XCTAssertTrue(app.buttons["Connect \(name) Goblin"].waitForExistence(timeout: 20), name)
      let picture = XCTAttachment(screenshot: app.screenshot())
      picture.name = "app-\(id)"
      picture.lifetime = .keepAlways
      add(picture)
    }
  }
}
