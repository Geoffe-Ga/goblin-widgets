/// Where everything goes in a Home Screen widget, worked out from its size.
///
/// iPhones differ by a few points, so the numbers scale from the height that the layout was
/// drawn at. Kept out of the views so the tests can check that nothing leaves the widget.
public struct SceneGeometry: Equatable, Sendable {
  public enum Kind: Sendable { case small, medium, large }

  public struct Hero: Equatable, Sendable {
    public var x: Double
    public var y: Double
    /// To the outer edge of the white border.
    public var radius: Double

    /// How large the head is drawn: one unit of the 128-unit drawing, in points.
    public var headScale: Double { radius / 90 }
    /// The face sits on the bubble's top edge, so it peeks from the eyes up. The tallest
    /// hat ends 95 units over the middle of the face.
    public var hatTop: Double { y - radius - 95 * headScale }
    public var earLeft: Double { x - 61 * headScale }
    public var earRight: Double { x + 61 * headScale }
    /// With the sticker's shadow.
    public var bottom: Double { y + radius * 1.07 }
  }

  public struct Mini: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var radius: Double
    /// How wide its words may be.
    public var room: Double
  }

  public var width: Double
  public var height: Double
  public var unit: Double
  public var hero: Hero
  public var minis: [Mini]
  public var hillTop: Double
  public var hillRise: Double

  public init(kind: Kind, width: Double, height: Double, hasBubbles: Bool) {
    self.width = width
    self.height = height
    let unit = height / (kind == .large ? 354 : 158)
    self.unit = unit
    switch kind {
    case .small:
      hero = Hero(x: width / 2, y: 92 * unit, radius: 42.5 * unit)
      minis = []
      hillTop = 112 * unit
      hillRise = 20 * unit
    case .medium:
      hero = Hero(x: 74 * unit, y: 102 * unit, radius: 48 * unit)
      hillTop = 104 * unit
      hillRise = 26 * unit
      let left = 139 * unit
      let room = (width - left - 9 * unit) / 3
      minis =
        hasBubbles
        ? (0..<3).map { Mini(x: left + room * (Double($0) + 0.5), y: 72 * unit, radius: 25 * unit, room: room) }
        : []
    case .large:
      hero =
        hasBubbles
        ? Hero(x: width / 2, y: 152 * unit, radius: 72 * unit)
        : Hero(x: width / 2, y: 190 * unit, radius: 90 * unit)
      hillTop = (hasBubbles ? 230 : 250) * unit
      hillRise = 36 * unit
      let room = (width - 16 * unit) / 3
      minis =
        hasBubbles
        ? (0..<3).map {
          Mini(x: 8 * unit + room * (Double($0) + 0.5), y: 263 * unit, radius: 27 * unit, room: room)
        }
        : []
    }
  }
}
