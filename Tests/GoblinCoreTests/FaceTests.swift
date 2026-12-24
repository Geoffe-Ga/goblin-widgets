import Foundation
import Testing

@testable import GoblinCore

@Suite("What a widget draws")
struct FaceTests {
  private func face(
    _ goblin: Goblin,
    reading: Reading?,
    isSignedIn: Bool = true,
    showsNumbers: Bool = true,
    now: Date = Fixture.noon
  ) -> WidgetFace {
    .make(
      goblin: goblin,
      source: isSignedIn ? .connected(reading) : .signedOut,
      showsNumbers: showsNumbers,
      now: now,
      calendar: Fixture.utc
    )
  }

  private func sample(_ goblin: Goblin, at date: Date = Fixture.noon) -> Reading {
    Reading(dashboard: .sample(goblin), fetchedAt: date)
  }

  @Test("A fresh reading shows its number, words and bubbles")
  func fresh() {
    let face = face(.macro, reading: sample(.macro))
    #expect(face.main == .init(value: "1,420", label: "calories"))
    #expect(face.bubbles.count == 3)
    #expect(face.line == "4 things logged today")
    #expect(face.spoken == "Macro Goblin. 1,420 calories. 86 g protein. 150 g carbs. 52 g fat. 4 things logged today")
    #expect(face.inline == "Macro: 1,420 calories")
  }

  @Test("Yesterday's calories are not today's")
  func newDay() {
    let tomorrow = Fixture.noon.addingTimeInterval(24 * 3600)
    let macro = face(.macro, reading: sample(.macro), now: tomorrow)
    #expect(macro.main == nil)
    #expect(macro.line == "A fresh day")
    #expect(face(.shoppin, reading: sample(.shoppin), now: tomorrow).main?.value == "6")
  }

  @Test("Signed out shows no numbers, even with a reading at hand", arguments: Goblin.allCases)
  func signedOut(goblin: Goblin) {
    let face = face(goblin, reading: sample(goblin), isSignedIn: false)
    #expect(face.main == nil && face.bubbles.isEmpty)
    #expect(face.line == "Open to connect")
  }

  @Test("A picture-only widget says nothing about what is inside", arguments: Goblin.allCases)
  func pictureOnly(goblin: Goblin) {
    let face = face(goblin, reading: sample(goblin), showsNumbers: false)
    #expect(face.main == nil && face.bubbles.isEmpty)
    #expect(face.spoken.allSatisfy { !$0.isNumber })
    #expect(face.inline == goblin.name)
  }

  @Test("An empty dashboard shows its own calm words")
  func empty() {
    let dashboard = Dashboard(goblin: .shoppin, main: nil, line: "Nothing on the list", empty: true)
    let face = face(.shoppin, reading: Reading(dashboard: dashboard, fetchedAt: Fixture.noon))
    #expect(face == WidgetFace(goblin: .shoppin, line: "Nothing on the list"))
  }

  @Test("With no answer yet, or one from another goblin, there is no number")
  func nothingYet() {
    #expect(face(.iron, reading: nil).line == "Back in a bit")
    #expect(face(.iron, reading: sample(.macro)).main == nil)
  }

  @Test("Calm words only: nothing is overdue, missed or behind", arguments: Goblin.allCases)
  func calm(goblin: Goblin) {
    let words = [goblin.greeting, goblin.summary, Dashboard.sample(goblin).line].joined(separator: " ").lowercased()
    for word in ["overdue", "missed", "late", "behind", "fail", "!"] {
      #expect(!words.contains(word), "\(goblin): \(word)")
    }
  }

  @Test("Midnight is a moment only for goblins about today")
  func moments() {
    let end = Fixture.noon.addingTimeInterval(1800)
    let midnight = Fixture.utc.startOfDay(for: Fixture.noon.addingTimeInterval(24 * 3600))
    #expect(
      GoblinReader.moments(for: .macro, now: Fixture.noon, until: end, calendar: Fixture.utc) == [
        Fixture.noon, midnight,
      ]
    )
    #expect(GoblinReader.moments(for: .mood, now: Fixture.noon, until: end, calendar: Fixture.utc) == [Fixture.noon])
  }
}

@Suite("The scene")
struct SceneTests {
  struct Size: Sendable {
    let kind: SceneGeometry.Kind
    let width: Double
    let height: Double
  }

  /// The smallest and largest iPhone sizes for each family, from Apple's guidelines.
  static let sizes: [Size] = [
    Size(kind: .small, width: 141, height: 141), Size(kind: .small, width: 158, height: 158),
    Size(kind: .small, width: 170, height: 170),
    Size(kind: .medium, width: 292, height: 141), Size(kind: .medium, width: 338, height: 158),
    Size(kind: .medium, width: 364, height: 170),
    Size(kind: .large, width: 292, height: 311), Size(kind: .large, width: 338, height: 354),
    Size(kind: .large, width: 364, height: 382),
  ]

  @Test("The hat, the ears and every bubble stay inside", arguments: sizes, [true, false])
  func inside(size: Size, hasBubbles: Bool) {
    let scene = SceneGeometry(kind: size.kind, width: size.width, height: size.height, hasBubbles: hasBubbles)
    #expect(scene.hero.hatTop >= 2)
    #expect(scene.hero.earLeft >= 4 && scene.hero.earRight <= size.width - 4)
    #expect(scene.hero.bottom <= size.height - 3)
    for mini in scene.minis {
      #expect(mini.x - mini.radius >= 4 && mini.x + mini.radius <= size.width - 4)
      #expect(mini.radius * 2 < mini.room)
      let gap =
        ((mini.x - scene.hero.x) * (mini.x - scene.hero.x)
        + (mini.y - scene.hero.y) * (mini.y - scene.hero.y)).squareRoot()
      #expect(gap > scene.hero.radius + mini.radius)
    }
  }

  @Test("Words keep AA contrast by day and at night", arguments: Goblin.allCases, [false, true])
  func contrast(goblin: Goblin, night: Bool) {
    let colors = goblin.colors(night: night)
    #expect(colors.sky.contrast(with: colors.wordsOnSky) >= 4.5)
    #expect(colors.hill.contrast(with: colors.wordsOnHill) >= 4.5)
    #expect(colors.bubble.contrast(with: Ink.dark) >= 4.5)
  }

  @Test("Contrast is measured as WCAG does")
  func ratio() {
    #expect(abs(RGB(0x000000).contrast(with: RGB(0xFFFFFF)) - 21) < 0.001)
    #expect(abs(RGB(0x777777).contrast(with: RGB(0xFFFFFF)) - 4.478) < 0.001)
  }
}
