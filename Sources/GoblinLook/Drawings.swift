import GoblinCore
import SwiftUI
import WidgetKit

/// The shared look's drawings, from the asset catalog that scripts/export-art.mjs writes.
enum Drawing {
  case head(Goblin)
  case tool(Goblin)
  case glyph(Glyph)

  var name: String {
    switch self {
    case .head(let goblin): "head-" + goblin.rawValue
    case .tool(let goblin): "tool-" + goblin.rawValue
    case .glyph(let glyph): "glyph-" + glyph.rawValue
    }
  }

  /// The drawing's size in its own units.
  var units: CGSize {
    switch self {
    case .head: CGSize(width: 128, height: 144)
    case .tool: CGSize(width: 128, height: 128)
    case .glyph: CGSize(width: 100, height: 100)
    }
  }
}

struct Picture: View {
  let drawing: Drawing
  /// Points per unit of the drawing.
  let scale: Double

  init(_ drawing: Drawing, scale: Double) {
    self.drawing = drawing
    self.scale = scale
  }

  var body: some View {
    Image(drawing.name, bundle: .module)
      .resizable()
      // On a tinted Home Screen the drawing keeps its lights and darks instead of going solid.
      .widgetAccentedRenderingMode(.desaturated)
      .frame(width: drawing.units.width * scale, height: drawing.units.height * scale)
      .accessibilityHidden(true)
  }
}

/// A bubble in the sticker style: pale fill, white border, and a solid shadow a little below.
struct StickerBubble: View {
  @Environment(\.widgetRenderingMode) private var renderingMode
  let fill: RGB
  let radius: Double

  var body: some View {
    ZStack {
      if renderingMode == .fullColor {
        Circle().fill(Color(Ink.dark)).opacity(0.2).offset(y: radius * 0.07)
        Circle().fill(.white)
        Circle().fill(Color(fill)).padding(radius * 0.13)
      } else {
        // On a tinted Home Screen only opacity is left of a color. A solid bubble would swallow
        // the number on it, so it turns into a faint disc with a bright rim.
        Circle().fill(.white).opacity(0.18)
        Circle().strokeBorder(.white, lineWidth: radius * 0.07)
      }
    }
    .frame(width: radius * 2, height: radius * 2)
  }
}

struct Hill: Shape {
  /// Where the hill meets the sides, and how far its curve is pulled up, both in points.
  let top: Double
  let rise: Double

  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX, y: top))
    path.addQuadCurve(
      to: CGPoint(x: rect.maxX, y: top),
      control: CGPoint(x: rect.midX, y: top - rise)
    )
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
    path.closeSubpath()
    return path
  }
}

extension Bundle {
  /// This module's resources, by a name that the tests can use too.
  static var lookResources: Bundle { .module }
}
