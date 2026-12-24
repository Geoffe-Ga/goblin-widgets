import CoreText
import GoblinCore
import SwiftUI

/// Baloo 2, the look's one typeface. Bundled, so it draws the same on every iPhone.
enum Lettering {
  enum Weight: String, CaseIterable {
    /// Numbers and lines.
    case bold = "Baloo2-Bold"
    /// Labels.
    case semibold = "Baloo2-SemiBold"

    var file: String { self == .bold ? "Baloo2-700" : "Baloo2-600" }
  }

  /// Registered once per process: a widget extension can't list a package's fonts in its Info.plist.
  static let isRegistered: Bool = Weight.allCases.allSatisfy { weight in
    guard let url = Bundle.module.url(forResource: weight.file, withExtension: "ttf") else { return false }
    return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
  }

  static func font(_ weight: Weight, size: Double) -> Font {
    _ = isRegistered
    return .custom(weight.rawValue, fixedSize: size)
  }

  /// How far a line's middle is above its baseline, per point of size: (1.078 - 0.524) / 2.
  static let middleOverBaseline = 0.277
}

/// One line of words that stands on a given baseline, as in the drawings, and shrinks to its room.
struct Words: View {
  let text: String
  let size: Double
  var weight: Lettering.Weight = .bold
  let color: RGB
  let x: Double
  let baseline: Double
  let room: Double
  var alignment: Alignment = .center

  var body: some View {
    Text(verbatim: text)
      .font(Lettering.font(weight, size: size))
      .foregroundStyle(Color(color))
      .lineLimit(1)
      .minimumScaleFactor(0.6)
      .frame(width: room, alignment: alignment)
      .position(x: x, y: baseline - Lettering.middleOverBaseline * size)
  }
}

extension Color {
  init(_ rgb: RGB) {
    self.init(
      .sRGB,
      red: Double(rgb.red) / 255,
      green: Double(rgb.green) / 255,
      blue: Double(rgb.blue) / 255
    )
  }
}
