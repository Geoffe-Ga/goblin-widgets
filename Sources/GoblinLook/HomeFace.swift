import GoblinCore
import SwiftUI
import WidgetKit

/// Sky and hill. iOS takes this away on a tinted or clear Home Screen, so it holds nothing to read.
public struct HomeBackground: View {
  @Environment(\.colorScheme) private var colorScheme
  let face: WidgetFace
  let kind: SceneGeometry.Kind

  public init(face: WidgetFace, kind: SceneGeometry.Kind) {
    self.face = face
    self.kind = kind
  }

  public var body: some View {
    let colors = face.goblin.colors(night: colorScheme == .dark)
    GeometryReader { proxy in
      let scene = SceneGeometry(
        kind: kind,
        width: proxy.size.width,
        height: proxy.size.height,
        hasBubbles: !face.bubbles.isEmpty
      )
      ZStack {
        Color(colors.sky)
        Hill(top: scene.hillTop, rise: scene.hillRise).fill(Color(colors.hill))
      }
    }
  }
}

/// A Home Screen widget: one big bubble with the goblin peeking over it, and up to three small ones.
public struct HomeFace: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.widgetRenderingMode) private var renderingMode
  @Environment(\.redactionReasons) private var redactionReasons
  let face: WidgetFace
  let kind: SceneGeometry.Kind

  public init(face: WidgetFace, kind: SceneGeometry.Kind) {
    self.face = face
    self.kind = kind
  }

  public var body: some View {
    GeometryReader { proxy in
      let scene = SceneGeometry(
        kind: kind,
        width: proxy.size.width,
        height: proxy.size.height,
        hasBubbles: !face.bubbles.isEmpty
      )
      ZStack(alignment: .topLeading) {
        HeroBubble(face: face, hero: scene.hero, unit: scene.unit)
        ForEach(Array(zip(scene.minis, face.bubbles).enumerated()), id: \.offset) { _, pair in
          SmallBubble(
            goblin: face.goblin,
            bubble: pair.1,
            place: pair.0,
            words: colors.wordsOnHill,
            valueSize: (kind == .large ? 15 : 13) * scene.unit,
            labelSize: (kind == .large ? 12.5 : 11) * scene.unit
          )
        }
        captions(scene)
      }
      .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: face.spoken(isHiding: redactionReasons.contains(.privacy))))
  }

  private var colors: (wordsOnSky: RGB, wordsOnHill: RGB) {
    // Without the background, the words stand on glass, and iOS sets their color.
    guard renderingMode == .fullColor else { return (Ink.cream, Ink.cream) }
    let scene = face.goblin.colors(night: colorScheme == .dark)
    return (scene.wordsOnSky, scene.wordsOnHill)
  }

  @ViewBuilder
  private func captions(_ scene: SceneGeometry) -> some View {
    switch kind {
    case .small: smallCaptions(scene)
    case .medium: mediumCaptions(scene)
    case .large: largeCaptions(scene)
    }
  }

  private func smallCaptions(_ scene: SceneGeometry) -> some View {
    Words(
      text: face.goblin.shortName,
      size: 14 * scene.unit,
      color: colors.wordsOnHill,
      x: scene.width / 2,
      baseline: 151 * scene.unit,
      room: scene.width - 24 * scene.unit
    )
  }

  @ViewBuilder
  private func mediumCaptions(_ scene: SceneGeometry) -> some View {
    let unit = scene.unit
    let left = 139 * unit
    let room = scene.width - left - 16 * unit
    Words(
      text: face.goblin.name,
      size: 14 * unit,
      color: colors.wordsOnSky,
      x: left + room / 2,
      baseline: 26 * unit,
      room: room,
      alignment: .trailing
    )
    Words(
      text: face.line,
      size: (face.bubbles.isEmpty ? 17 : 13) * unit,
      color: colors.wordsOnHill,
      x: left + (scene.width - left - 9 * unit) / 2,
      baseline: (face.bubbles.isEmpty ? 130 : 146) * unit,
      room: scene.width - left - 14 * unit
    )
  }

  @ViewBuilder
  private func largeCaptions(_ scene: SceneGeometry) -> some View {
    let unit = scene.unit
    let room = 92 * unit
    ForEach(Array([face.goblin.shortName, "Goblin"].enumerated()), id: \.offset) { row, word in
      Words(
        text: word,
        size: 16 * unit,
        color: colors.wordsOnSky,
        x: scene.width - 16 * unit - room / 2,
        baseline: (30 + 17 * Double(row)) * unit,
        room: room,
        alignment: .trailing
      )
    }
    Words(
      text: face.line,
      size: (face.bubbles.isEmpty ? 19 : 16.5) * unit,
      color: colors.wordsOnHill,
      x: scene.width / 2,
      baseline: (face.bubbles.isEmpty ? 326 : 341) * unit,
      room: scene.width - 32 * unit
    )
  }
}

struct HeroBubble: View {
  let face: WidgetFace
  let hero: SceneGeometry.Hero
  let unit: Double

  var body: some View {
    let radius = hero.radius
    ZStack(alignment: .topLeading) {
      // The middle of the face is 96 of 144 units down, and it sits on the bubble's top edge.
      Picture(.head(face.goblin), scale: hero.headScale)
        .position(x: hero.x, y: hero.y - radius - 24 * hero.headScale)
      StickerBubble(fill: face.goblin.colors(night: false).bubble, radius: radius)
        .position(x: hero.x, y: hero.y)
      if let main = face.main {
        Picture(.tool(face.goblin), scale: radius / 125)
          .position(x: hero.x, y: hero.y - radius * 0.42)
        Group {
          Words(
            text: main.value,
            size: min(radius * 0.56, radius * 2.9 / Double(max(main.value.count, 3))),
            color: Ink.dark,
            x: hero.x,
            baseline: hero.y + radius * (main.label.isEmpty ? 0.36 : 0.27),
            room: radius * 1.6
          )
          Words(
            text: main.label,
            size: max(radius * 0.23, 10.5 * unit),
            weight: .semibold,
            color: Ink.dark,
            x: hero.x,
            baseline: hero.y + radius * 0.56,
            room: radius * 1.42
          )
        }
        .privacySensitive(face.goblin.isPrivate)
      } else {
        Picture(.tool(face.goblin), scale: radius / 72)
          .position(x: hero.x, y: hero.y)
      }
    }
    .widgetAccentable()
  }
}

struct SmallBubble: View {
  let goblin: Goblin
  let bubble: Dashboard.Bubble
  let place: SceneGeometry.Mini
  let words: RGB
  let valueSize: Double
  let labelSize: Double

  var body: some View {
    let valueLine = place.y + place.radius + valueSize * 1.02
    ZStack(alignment: .topLeading) {
      StickerBubble(fill: goblin.colors(night: false).bubble, radius: place.radius)
        .position(x: place.x, y: place.y)
      if let glyph = bubble.glyph {
        Picture(.glyph(glyph), scale: place.radius * 0.014)
          .position(x: place.x, y: place.y)
      } else {
        Picture(.tool(goblin), scale: place.radius * 0.012)
          .position(x: place.x, y: place.y)
      }
      Group {
        Words(
          text: bubble.value,
          size: valueSize,
          color: words,
          x: place.x,
          baseline: valueLine,
          room: place.room - 2
        )
        Words(
          text: bubble.label,
          size: labelSize,
          weight: .semibold,
          color: words,
          x: place.x,
          baseline: valueLine + labelSize * 1.05,
          room: place.room - 2
        )
      }
      .privacySensitive(goblin.isPrivate)
    }
  }
}
