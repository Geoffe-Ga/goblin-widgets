import Foundation

/// How much a placed widget shows. The person picks it in Edit Widget.
public enum Detail: String, CaseIterable, Sendable {
  /// Numbers, except that a private goblin shows only its picture on the Lock Screen.
  case automatic
  case numbers
  case picture

  public func showsNumbers(for goblin: Goblin, onLockScreen: Bool) -> Bool {
    switch self {
    case .automatic: !(goblin.isPrivate && onLockScreen)
    case .numbers: true
    case .picture: false
    }
  }
}

/// A saved answer from a goblin and when it came.
public struct Reading: Codable, Equatable, Sendable {
  public var dashboard: Dashboard
  public var fetchedAt: Date

  public init(dashboard: Dashboard, fetchedAt: Date) {
    self.dashboard = dashboard
    self.fetchedAt = fetchedAt
  }
}

/// What a widget has to draw from.
public enum Source: Equatable, Sendable {
  /// Nobody has signed in to this goblin yet, or the sign-in has ended.
  case signedOut
  /// Signed in, with the last good answer if there has been one.
  case connected(Reading?)

  public var reading: Reading? {
    switch self {
    case .signedOut: nil
    case .connected(let reading): reading
    }
  }
}

/// Everything a widget draws, worked out ahead of the views.
public struct WidgetFace: Equatable, Sendable {
  public var goblin: Goblin
  /// Nil when the widget shows only the goblin and its tool.
  public var main: Dashboard.Main?
  public var bubbles: [Dashboard.Bubble]
  public var line: String

  public init(
    goblin: Goblin,
    main: Dashboard.Main? = nil,
    bubbles: [Dashboard.Bubble] = [],
    line: String
  ) {
    self.goblin = goblin
    self.main = main
    self.bubbles = bubbles
    self.line = line
  }

  public static func make(
    goblin: Goblin,
    source: Source,
    showsNumbers: Bool,
    now: Date,
    calendar: Calendar
  ) -> WidgetFace {
    guard source != .signedOut else {
      return WidgetFace(goblin: goblin, line: "Open to connect")
    }
    guard showsNumbers else {
      return WidgetFace(goblin: goblin, line: goblin.greeting)
    }
    guard let reading = source.reading, reading.dashboard.goblin == goblin else {
      return WidgetFace(goblin: goblin, line: "Back in a bit")
    }
    if goblin.isAboutToday, !calendar.isDate(reading.fetchedAt, inSameDayAs: now) {
      return WidgetFace(goblin: goblin, line: "A fresh day")
    }
    let safe = PrivacyFilter.apply(to: reading.dashboard)
    guard !safe.empty, let main = safe.main else {
      return WidgetFace(goblin: goblin, line: safe.line)
    }
    return WidgetFace(goblin: goblin, main: main, bubbles: safe.bubbles, line: safe.line)
  }

  /// What VoiceOver says.
  public var spoken: String {
    var parts = [goblin.name]
    if let main { parts.append([main.value, main.label].filter { !$0.isEmpty }.joined(separator: " ")) }
    parts += bubbles.map { $0.value + " " + $0.label }
    parts.append(line)
    return parts.joined(separator: ". ")
  }

  /// One line for the place above the Lock Screen clock.
  public var inline: String {
    guard let main else { return goblin.name }
    return goblin.shortName + ": " + [main.value, main.label].filter { !$0.isEmpty }.joined(separator: " ")
  }
}

extension Goblin {
  /// Said when the widget shows no numbers. It gives nothing away.
  var greeting: String {
    switch self {
    case .macro: "Your food log"
    case .iron: "Your workouts"
    case .habit: "Your habits"
    case .mood: "Whenever you like"
    case .gumption: "One small ask is plenty"
    case .freedom: "Here when you want me"
    case .shoppin: "Your wishlist"
    case .wavelength: "Pick a phase to start"
    }
  }
}
