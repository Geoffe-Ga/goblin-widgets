import AppIntents
import GoblinCore
import GoblinLive
import GoblinLook
import SwiftUI
import WidgetKit

/// The choice in Edit Widget.
enum ShownDetail: String, AppEnum {
  case automatic
  case numbers
  case picture

  static let typeDisplayRepresentation: TypeDisplayRepresentation = "What it shows"
  static let caseDisplayRepresentations: [ShownDetail: DisplayRepresentation] = [
    .automatic: DisplayRepresentation(
      title: "Automatic",
      subtitle: "Mood, Gumption and Freedom show no numbers on the Lock Screen"
    ),
    .numbers: "Numbers",
    .picture: "Just the goblin",
  ]

  var detail: Detail {
    switch self {
    case .automatic: .automatic
    case .numbers: .numbers
    case .picture: .picture
    }
  }
}

struct GoblinWidgetIntent: WidgetConfigurationIntent {
  static let title: LocalizedStringResource = "Goblin"
  static let description = IntentDescription("Pick how much this widget shows.")

  @Parameter(title: "Show", default: .automatic)
  var shown: ShownDetail
}

struct GoblinEntry: TimelineEntry {
  let date: Date
  let face: WidgetFace
}

struct GoblinProvider: AppIntentTimelineProvider {
  let goblin: Goblin

  func placeholder(in _: Context) -> GoblinEntry {
    GoblinEntry(date: .now, face: WidgetFace(goblin: goblin, line: goblin.name))
  }

  func snapshot(for intent: GoblinWidgetIntent, in context: Context) async -> GoblinEntry {
    guard context.isPreview else { return await look(intent, context).entries[0] }
    // The gallery shows made-up numbers, so that people see what they would get.
    let sample = Reading(dashboard: .sample(goblin), fetchedAt: .now)
    return entry(from: .connected(sample), intent, context, at: .now)
  }

  func timeline(for intent: GoblinWidgetIntent, in context: Context) async -> Timeline<GoblinEntry> {
    await look(intent, context)
  }

  private func look(_ intent: GoblinWidgetIntent, _ context: Context) async -> Timeline<GoblinEntry> {
    let now = Date.now
    let look = await Live.reader.look(at: goblin, now: now)
    let moments = GoblinReader.moments(for: goblin, reading: look.source.reading, now: now, calendar: .current)
    return Timeline(
      entries: moments.map { entry(from: look.source, intent, context, at: $0) },
      policy: .after(look.nextLook)
    )
  }

  private func entry(
    from source: Source,
    _ intent: GoblinWidgetIntent,
    _ context: Context,
    at date: Date
  ) -> GoblinEntry {
    let face = WidgetFace.make(
      goblin: goblin,
      source: source,
      showsNumbers: intent.shown.detail.showsNumbers(for: goblin, onLockScreen: context.family.isOnLockScreen),
      now: date,
      calendar: .current
    )
    return GoblinEntry(date: date, face: face)
  }
}

extension WidgetFamily {
  var isOnLockScreen: Bool {
    switch self {
    case .accessoryCircular, .accessoryRectangular, .accessoryInline: true
    default: false
    }
  }
}

struct GoblinWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: GoblinEntry

  var body: some View {
    content
      .containerBackground(for: .widget) {
        if let kind = homeKind { HomeBackground(face: entry.face, kind: kind) }
      }
      .widgetURL(URL(string: "goblinwidgets://goblin/" + entry.face.goblin.rawValue))
  }

  private var homeKind: SceneGeometry.Kind? {
    switch family {
    case .systemSmall: .small
    case .systemMedium: .medium
    case .systemLarge: .large
    default: nil
    }
  }

  @ViewBuilder
  private var content: some View {
    if let kind = homeKind {
      HomeFace(face: entry.face, kind: kind)
    } else {
      switch family {
      case .accessoryCircular: LockFace(face: entry.face, kind: .circular)
      case .accessoryRectangular: LockFace(face: entry.face, kind: .rectangular)
      default: LockFace(face: entry.face, kind: .inline)
      }
    }
  }
}

@MainActor
func goblinWidget(_ goblin: Goblin) -> some WidgetConfiguration {
  AppIntentConfiguration(
    kind: "goblin." + goblin.rawValue,
    intent: GoblinWidgetIntent.self,
    provider: GoblinProvider(goblin: goblin)
  ) { entry in
    GoblinWidgetView(entry: entry)
  }
  .configurationDisplayName(Text(verbatim: goblin.name))
  .description(Text(verbatim: goblin.summary))
  .supportedFamilies([
    .systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline,
  ])
  .contentMarginsDisabled()
  // StandBy shows Home Screen sizes on a locked iPhone, so private goblins aren't offered there.
  .disfavoredLocations([.standBy], for: goblin.isPrivate ? [.systemSmall] : [])
}
