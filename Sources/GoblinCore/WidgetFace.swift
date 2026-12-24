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

  /// When its numbers stop being true: at midnight if they are about today, else after a day.
  public func end(for goblin: Goblin, calendar: Calendar) -> Date {
    let nextDay = fetchedAt.addingTimeInterval(24 * 3600)
    guard goblin.isAboutToday else { return nextDay }
    let midnight = DateComponents(hour: 0)
    return calendar.nextDate(after: fetchedAt, matching: midnight, matchingPolicy: .nextTime) ?? nextDay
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
    // An answer from the future was saved while the clock was wrong, so its age means nothing.
    guard
      let reading = source.reading,
      reading.dashboard.goblin == goblin,
      reading.fetchedAt.timeIntervalSince(now) < 5 * 60
    else {
      return WidgetFace(goblin: goblin, line: "Back in a bit")
    }
    guard now < reading.end(for: goblin, calendar: calendar) else {
      return WidgetFace(goblin: goblin, line: goblin.isAboutToday ? "A fresh day" : "Back in a bit")
    }
    let safe = PrivacyFilter.apply(to: reading.dashboard)
    guard !safe.empty, let main = safe.main else {
      return WidgetFace(goblin: goblin, line: safe.line)
    }
    return WidgetFace(goblin: goblin, main: main, bubbles: safe.bubbles, line: safe.line)
  }

  /// What VoiceOver says. While iOS hides private things, it says only whose widget this is.
  public func spoken(isHiding: Bool = false) -> String {
    if isHiding && goblin.isPrivate { return goblin.name }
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
