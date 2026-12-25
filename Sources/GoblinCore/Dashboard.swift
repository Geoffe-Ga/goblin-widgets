import Foundation

/// The small pictures the shared look has for the little bubbles.
public enum Glyph: String, CaseIterable, Codable, Sendable {
  case anchor, avocado, bag, barbell, bird, book, bread, calm, dumbbell, egg, flag, half
  case hopeful, kettle, mail, mat, no, partly, shoe, spark, step1, step2, step3, think, tired, wait, yes
}

/// What a goblin's read-only dashboard tool returns, less everything a widget has no use for.
///
/// The tool also sends Freedom's titles, Gumption's asks and Mood's wheel. They are not
/// declared here on purpose: what is never decoded can't be drawn, cached or logged.
public struct Dashboard: Codable, Equatable, Sendable {
  public struct Main: Codable, Equatable, Sendable {
    public var value: String
    public var label: String

    public init(value: String, label: String) {
      self.value = value
      self.label = label
    }
  }

  public struct Bubble: Codable, Equatable, Sendable {
    public var glyph: Glyph?
    public var value: String
    public var label: String

    public init(glyph: Glyph?, value: String, label: String) {
      self.glyph = glyph
      self.value = value
      self.label = label
    }

    public init(from decoder: any Decoder) throws {
      let box = try decoder.container(keyedBy: CodingKeys.self)
      // A picture this app doesn't have yet is left out. It is no reason to lose the number.
      glyph = try box.decodeIfPresent(String.self, forKey: .glyph).flatMap(Glyph.init(rawValue:))
      value = try box.decode(String.self, forKey: .value)
      label = try box.decode(String.self, forKey: .label)
    }
  }

  public static let supportedVersion = 1

  public var version: Int
  public var goblin: Goblin
  public var empty: Bool
  public var main: Main?
  public var line: String
  public var bubbles: [Bubble]

  public init(
    goblin: Goblin,
    main: Main?,
    line: String,
    bubbles: [Bubble] = [],
    empty: Bool = false
  ) {
    version = Self.supportedVersion
    self.goblin = goblin
    self.empty = empty
    self.main = main
    self.line = line
    self.bubbles = bubbles
  }
}
