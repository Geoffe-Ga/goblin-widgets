import GoblinCore
import SwiftUI
import WidgetKit

/// Eight widgets, one for each goblin, so that each has its own place in the widget gallery.
@main
struct GoblinWidgetBundle: WidgetBundle {
  var body: some Widget {
    MacroWidget()
    IronWidget()
    HabitWidget()
    MoodWidget()
    GumptionWidget()
    FreedomWidget()
    ShoppinWidget()
    WavelengthWidget()
  }
}

struct MacroWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.macro) }
}

struct IronWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.iron) }
}

struct HabitWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.habit) }
}

struct MoodWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.mood) }
}

struct GumptionWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.gumption) }
}

struct FreedomWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.freedom) }
}

struct ShoppinWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.shoppin) }
}

struct WavelengthWidget: Widget {
  var body: some WidgetConfiguration { goblinWidget(.wavelength) }
}
