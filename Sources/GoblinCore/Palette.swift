/// A color as three bytes. SwiftUI's `Color` is made from it in GoblinLook.
public struct RGB: Hashable, Sendable {
  public let red: UInt8
  public let green: UInt8
  public let blue: UInt8

  public init(_ hex: UInt32) {
    red = UInt8((hex >> 16) & 0xFF)
    green = UInt8((hex >> 8) & 0xFF)
    blue = UInt8(hex & 0xFF)
  }

  /// WCAG relative luminance.
  public var luminance: Double {
    func linear(_ byte: UInt8) -> Double {
      let value = Double(byte) / 255
      return value <= 0.04045 ? value / 12.92 : pow24((value + 0.055) / 1.055)
    }
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
  }

  /// WCAG contrast ratio, from 1 to 21.
  public func contrast(with other: RGB) -> Double {
    let pair = [luminance, other.luminance].sorted()
    return (pair[1] + 0.05) / (pair[0] + 0.05)
  }
}

public enum Ink {
  public static let dark = RGB(0x1F1C17)
  public static let cream = RGB(0xFBF8F0)
}

/// One goblin's scene colors, for day or for night.
public struct SceneColors: Hashable, Sendable {
  public let sky: RGB
  public let hill: RGB
  public let bubble: RGB

  public var wordsOnSky: RGB { Self.readable(on: sky) }
  public var wordsOnHill: RGB { Self.readable(on: hill) }

  /// Ink or cream, whichever reads better. Words are never set in a stage color.
  static func readable(on ground: RGB) -> RGB {
    ground.contrast(with: Ink.dark) >= ground.contrast(with: Ink.cream) ? Ink.dark : Ink.cream
  }
}

extension Goblin {
  /// The values in the shared look's `colors.json`.
  public func colors(night: Bool) -> SceneColors {
    SceneColors(
      sky: night ? stage.nightSky : stage.sky,
      hill: night ? stage.nightHill : stage.hill,
      bubble: stage.bubble
    )
  }

  private var stage: StageColors {
    switch self {
    case .macro: .beige
    case .iron, .habit, .shoppin: .orange
    case .mood: .purple
    case .gumption: .red
    case .freedom: .teal
    case .wavelength: .yellow
    }
  }
}

/// The colors that one APTITUDE stage gives to a scene.
private struct StageColors {
  let sky: RGB
  let hill: RGB
  let nightSky: RGB
  let nightHill: RGB
  let bubble: RGB

  static let beige = Self(
    sky: RGB(0xF3EDE4),
    hill: RGB(0xCBB68E),
    nightSky: RGB(0x312C23),
    nightHill: RGB(0x665C48),
    bubble: RGB(0xF0EBDF)
  )
  static let orange = Self(
    sky: RGB(0xF6E1CC),
    hill: RGB(0xD9822B),
    nightSky: RGB(0x342413),
    nightHill: RGB(0x6D441C),
    bubble: RGB(0xF4DCC4)
  )
  static let purple = Self(
    sky: RGB(0xDBD4E7),
    hill: RGB(0x6B4C9A),
    nightSky: RGB(0x221B25),
    nightHill: RGB(0x3B2C4E),
    bubble: RGB(0xD6CDE3)
  )
  static let red = Self(
    sky: RGB(0xEDCFCD),
    hill: RGB(0xB5362E),
    nightSky: RGB(0x2E1814),
    nightHill: RGB(0x5C221D),
    bubble: RGB(0xEAC7C4)
  )
  static let teal = Self(
    sky: RGB(0xC9DDDD),
    hill: RGB(0x1F7272),
    nightSky: RGB(0x16211F),
    nightHill: RGB(0x193D3C),
    bubble: RGB(0xC3DFDF)
  )
  static let yellow = Self(
    sky: RGB(0xF8EDCC),
    hill: RGB(0xE0B52A),
    nightSky: RGB(0x352C13),
    nightHill: RGB(0x705B1B),
    bubble: RGB(0xF6EAC3)
  )
}
