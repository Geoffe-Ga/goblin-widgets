import Foundation

/// The eight goblins on the Workshop, in catalog order.
public enum Goblin: String, CaseIterable, Codable, Sendable, Identifiable {
  case macro, iron, habit, mood, gumption, freedom, shoppin, wavelength

  public var id: String { rawValue }

  public var shortName: String {
    switch self {
    case .macro: "Macro"
    case .iron: "Iron"
    case .habit: "Habit"
    case .mood: "Mood"
    case .gumption: "Gumption"
    case .freedom: "Freedom"
    case .shoppin: "Shoppin’"
    case .wavelength: "Wavelength"
    }
  }

  public var name: String { shortName + " Goblin" }

  /// One line for the widget gallery.
  public var summary: String {
    switch self {
    case .macro: "Today’s calories, protein, carbs and fat."
    case .iron: "Where you are in your workout."
    case .habit: "What’s done today, and what’s open."
    case .mood: "How many times you checked in this week."
    case .gumption: "Your asking streak."
    case .freedom: "How many moments are waiting."
    case .shoppin: "What’s on your wishlist."
    case .wavelength: "A phase and three words for it."
    }
  }

  /// Goblins that hold private writing or feelings. A widget is on a screen that other
  /// people can see, so these show counts at most, and only a picture on the Lock Screen.
  public var isPrivate: Bool {
    switch self {
    case .mood, .gumption, .freedom: true
    case .macro, .iron, .habit, .shoppin, .wavelength: false
    }
  }

  /// Goblins whose numbers are about today, so yesterday's numbers must not be shown.
  public var isAboutToday: Bool {
    switch self {
    case .macro, .iron, .habit: true
    case .mood, .gumption, .freedom, .shoppin, .wavelength: false
    }
  }

  /// The read-only tool that returns this goblin's dashboard.
  public var dashboardTool: String {
    self == .iron ? "iron_goblin_show_dashboard" : rawValue + "_show_dashboard"
  }

  /// The one scope a widget asks for. It never asks for a write scope.
  public var readScope: String {
    switch self {
    case .macro: "nutrition:read"
    case .iron: "workouts:read"
    default: rawValue + ":read"
    }
  }
}
