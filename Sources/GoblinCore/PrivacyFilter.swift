import Foundation

/// Takes out of a dashboard what must not reach a widget, before anything is saved or drawn.
///
/// For the private goblins this keeps only what is on a list here. Text from the server is
/// dropped unless it is listed, so a new field or a new phrase stays hidden until someone
/// decides that it can show.
public enum PrivacyFilter {
  struct Rule {
    /// The only labels a number may carry.
    let mainLabels: Set<String>
    /// What the main bubble may say when there is no number, word for word.
    var mainWords: [Dashboard.Main] = []
    let bubbleLabels: Set<String>
    /// Fixed words in place of the server's line.
    let line: String
    let emptyLine: String
  }

  static func rule(for goblin: Goblin) -> Rule? {
    switch goblin {
    case .mood:
      // The little bubbles name feelings, so none of them show.
      Rule(
        mainLabels: ["check-in", "check-ins"],
        bubbleLabels: [],
        line: "This week",
        emptyLine: "Whenever you like"
      )
    case .gumption:
      Rule(
        mainLabels: ["days in a row", "day in a row"],
        mainWords: [.init(value: "Day 1", label: "when you like")],
        // The second three are from before the dashboard counted asks by level.
        bubbleLabels: ["easy", "medium", "hard", "said yes", "said no", "partly"],
        line: "One small ask is plenty",
        emptyLine: "Whenever you’re ready"
      )
    case .freedom:
      Rule(
        mainLabels: ["waiting"],
        bubbleLabels: ["noted", "under way", "checked off"],
        line: "No hurry on any of them",
        emptyLine: "Nothing waiting"
      )
    case .macro, .iron, .habit, .shoppin, .wavelength:
      nil
    }
  }

  public static func apply(to dashboard: Dashboard) -> Dashboard {
    var safe = dashboard
    guard let rule = rule(for: dashboard.goblin) else {
      safe.line = tidy(dashboard.line, limit: 34)
      safe.main = dashboard.main.map {
        .init(value: tidy($0.value, limit: 10), label: tidy($0.label, limit: 16))
      }
      safe.bubbles = dashboard.bubbles.prefix(3).map {
        .init(glyph: $0.glyph, value: tidy($0.value, limit: 10), label: tidy($0.label, limit: 14))
      }
      return safe
    }
    safe.line = dashboard.empty ? rule.emptyLine : rule.line
    safe.main = dashboard.main.flatMap { main in
      if rule.mainWords.contains(main) { return main }
      guard isCount(main.value) else { return nil }
      return .init(value: main.value, label: rule.mainLabels.contains(main.label) ? main.label : "")
    }
    safe.bubbles = dashboard.bubbles.prefix(3).filter {
      isCount($0.value) && rule.bubbleLabels.contains($0.label)
    }
    return safe
  }

  /// Digits only, so that no sentence can pass as a number.
  static func isCount(_ text: String) -> Bool {
    !text.isEmpty && text.count <= 4 && text.allSatisfy { $0.isASCII && $0.isNumber }
  }

  static func tidy(_ text: String, limit: Int) -> String {
    let flat = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    return flat.count <= limit ? flat : flat.prefix(limit - 1).trimmingCharacters(in: .whitespaces) + "…"
  }
}
