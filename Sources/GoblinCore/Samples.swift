extension Dashboard {
  /// Made-up numbers for the widget gallery, previews and tests. Never shown as the person's own:
  /// the gallery is the only place in the app that draws them.
  public static func sample(_ goblin: Goblin) -> Dashboard {
    Dashboard(goblin: goblin, main: goblin.sampleMain, line: goblin.sampleLine, bubbles: goblin.sampleBubbles)
  }
}

extension Goblin {
  fileprivate var sampleMain: Dashboard.Main {
    switch self {
    case .macro: .init(value: "1,420", label: "calories")
    case .iron: .init(value: "2 of 3", label: "lifts done")
    case .habit: .init(value: "2 of 3", label: "done today")
    case .mood: .init(value: "7", label: "check-ins")
    case .gumption: .init(value: "5", label: "days in a row")
    case .freedom: .init(value: "3", label: "waiting")
    case .shoppin: .init(value: "6", label: "on the list")
    case .wavelength: .init(value: "Rising", label: "phase 1 of 6")
    }
  }

  fileprivate var sampleLine: String {
    switch self {
    case .macro: "4 things logged today"
    case .iron: "Shoulder press is next"
    case .habit: "Reading, whenever you like"
    case .mood: "This week"
    case .gumption: "One small ask is plenty"
    case .freedom: "No hurry on any of them"
    case .shoppin: "One is ready to decide"
    case .wavelength: "Three words for this phase"
    }
  }

  fileprivate var sampleBubbles: [Dashboard.Bubble] {
    switch self {
    case .macro:
      [
        .init(glyph: .egg, value: "86 g", label: "protein"),
        .init(glyph: .bread, value: "150 g", label: "carbs"),
        .init(glyph: .avocado, value: "52 g", label: "fat"),
      ]
    case .iron:
      [
        .init(glyph: .barbell, value: "95 lb", label: "squat"),
        .init(glyph: .kettle, value: "60 lb", label: "row"),
        .init(glyph: .dumbbell, value: "40 lb", label: "press"),
      ]
    case .habit:
      [
        .init(glyph: .shoe, value: "Done", label: "walk"),
        .init(glyph: .mat, value: "Done", label: "stretch"),
        .init(glyph: .book, value: "Open", label: "read"),
      ]
    case .mood: []
    case .gumption:
      [
        .init(glyph: .yes, value: "3", label: "said yes"),
        .init(glyph: .no, value: "4", label: "said no"),
        .init(glyph: .partly, value: "1", label: "partly"),
      ]
    case .freedom:
      [
        .init(glyph: .mail, value: "2", label: "noted"),
        .init(glyph: .half, value: "1", label: "under way"),
        .init(glyph: .bird, value: "5", label: "checked off"),
      ]
    case .shoppin:
      [
        .init(glyph: .think, value: "3", label: "thinking"),
        .init(glyph: .wait, value: "2", label: "waiting"),
        .init(glyph: .bag, value: "1", label: "ready"),
      ]
    case .wavelength:
      [
        .init(glyph: .anchor, value: "Beige", label: "commitment"),
        .init(glyph: .spark, value: "Purple", label: "inspiration"),
        .init(glyph: .flag, value: "Red", label: "leading"),
      ]
    }
  }
}
