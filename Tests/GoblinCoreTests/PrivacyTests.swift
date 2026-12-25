import Foundation
import Testing

@testable import GoblinCore

@Suite("What a private goblin lets out")
struct PrivacyTests {
  private func json(_ dashboard: Dashboard) throws -> String {
    text(try JSONEncoder().encode(dashboard))
  }

  @Test("Freedom keeps its counts and loses its titles")
  func freedomTitles() throws {
    let dashboard = try DashboardClient.dashboard(in: Data(Fixture.freedom.utf8), for: .freedom)
    #expect(dashboard.main == .init(value: "3", label: "waiting"))
    #expect(dashboard.bubbles.map(\.label) == ["noted"])
    #expect(dashboard.line == "No hurry on any of them")
    #expect(try !json(dashboard).localizedCaseInsensitiveContains("bus"))
  }

  @Test("Mood never names a feeling")
  func moodWords() throws {
    let raw = Dashboard(
      goblin: .mood,
      main: .init(value: "7", label: "check-ins"),
      line: "Mostly furious",
      bubbles: [.init(glyph: .tired, value: "4", label: "furious")]
    )
    let safe = PrivacyFilter.apply(to: raw)
    #expect(safe.main?.value == "7")
    #expect(safe.bubbles.isEmpty)
    #expect(try !json(safe).contains("furious"))
  }

  @Test("Gumption doesn't show the ask")
  func gumptionAsk() throws {
    let raw = Dashboard(
      goblin: .gumption,
      main: .init(value: "5", label: "Ask Sam out"),
      line: "Next: ask Sam out",
      bubbles: [.init(glyph: .yes, value: "Sam", label: "said yes")]
    )
    let safe = PrivacyFilter.apply(to: raw)
    #expect(safe.main == .init(value: "5", label: ""))
    #expect(try !json(safe).contains("Sam"))
  }

  @Test(
    "Gumption counts asks by level, and by answer from a server that hasn't changed yet",
    arguments: [
      [("step1", "easy"), ("step2", "medium"), ("step3", "hard")],
      [("yes", "said yes"), ("no", "said no"), ("partly", "partly")],
    ]
  )
  func gumptionCounts(bubbles: [(glyph: String, label: String)]) throws {
    let sent = bubbles.map { #"{"glyph": "\#($0.glyph)", "value": "2", "label": "\#($0.label)"}"# }
    let dashboard = try DashboardClient.dashboard(
      in: Data(Fixture.gumption(bubbles: sent.joined(separator: ",")).utf8),
      for: .gumption
    )
    #expect(dashboard.bubbles.map(\.label) == bubbles.map(\.label))
    #expect(dashboard.bubbles.map(\.glyph?.rawValue) == bubbles.map(\.glyph))
  }

  @Test(
    "Gumption's streak keeps its words, also at one day and at none",
    arguments: [("5", "days in a row"), ("1", "day in a row"), ("Day 1", "when you like")]
  )
  func gumptionStreak(value: String, label: String) throws {
    let main = #"{"value": "\#(value)", "label": "\#(label)"}"#
    let bubble = #"{"glyph": "step1", "value": "2", "label": "easy"}"#
    let dashboard = try DashboardClient.dashboard(
      in: Data(Fixture.gumption(main: main, bubbles: bubble).utf8),
      for: .gumption
    )
    #expect(dashboard.main == .init(value: value, label: label))
    #expect(dashboard.bubbles.count == 1)
  }

  @Test("Gumption's fixed words show only as a pair", arguments: [("Day 1", "ask Sam out"), ("Sam", "when you like")])
  func gumptionWords(value: String, label: String) {
    let raw = Dashboard(goblin: .gumption, main: .init(value: value, label: label), line: "")
    #expect(PrivacyFilter.apply(to: raw).main == nil)
  }

  @Test("Words in the place of a private count are dropped", arguments: ["", "Sam", "12345", "1 more", "٣"])
  func wordsAsCount(value: String) {
    let raw = Dashboard(goblin: .freedom, main: .init(value: value, label: "waiting"), line: "")
    #expect(PrivacyFilter.apply(to: raw).main == nil)
  }

  @Test("An empty private goblin has fixed words too", arguments: Goblin.allCases.filter(\.isPrivate))
  func emptyLine(goblin: Goblin) {
    let raw = Dashboard(goblin: goblin, main: nil, line: "Secret", empty: true)
    #expect(!PrivacyFilter.apply(to: raw).line.contains("Secret"))
  }

  @Test("The filter covers exactly the private goblins")
  func coverage() {
    for goblin in Goblin.allCases {
      #expect((PrivacyFilter.rule(for: goblin) != nil) == goblin.isPrivate)
    }
  }

  @Test("Filtering twice changes nothing more", arguments: Goblin.allCases)
  func idempotent(goblin: Goblin) {
    let once = PrivacyFilter.apply(to: .sample(goblin))
    #expect(PrivacyFilter.apply(to: once) == once)
    #expect(once == .sample(goblin))
  }

  @Test("Long or broken text is cut to its room")
  func tidy() {
    #expect(PrivacyFilter.tidy("two\nlines", limit: 34) == "two lines")
    #expect(PrivacyFilter.tidy("abcdef", limit: 6) == "abcdef")
    #expect(PrivacyFilter.tidy("abcdefg", limit: 6) == "abcde…")
  }

  @Test("The cache can't be handed private words")
  func cache() throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let cache = ReadingCache(directory: folder)
    let raw = Dashboard(goblin: .mood, main: .init(value: "2", label: "check-ins"), line: "Mostly furious")
    try cache.save(Reading(dashboard: raw, fetchedAt: Fixture.noon))
    let onDisk = try String(contentsOf: folder.appending(path: "mood.json"), encoding: .utf8)
    #expect(!onDisk.contains("furious"))
    #expect(cache.reading(for: .mood)?.dashboard.main?.value == "2")
  }

  @Test("Only a private goblin on the Lock Screen hides its numbers by default")
  func automaticDetail() {
    for goblin in Goblin.allCases {
      #expect(Detail.automatic.showsNumbers(for: goblin, onLockScreen: false))
      #expect(Detail.automatic.showsNumbers(for: goblin, onLockScreen: true) == !goblin.isPrivate)
      #expect(Detail.numbers.showsNumbers(for: goblin, onLockScreen: true))
      #expect(!Detail.picture.showsNumbers(for: goblin, onLockScreen: false))
    }
  }
}
