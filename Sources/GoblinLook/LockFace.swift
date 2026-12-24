import GoblinCore
import SwiftUI
import WidgetKit

/// The Lock Screen shapes. iOS draws them in one color, so they rely on shape and words alone.
public struct LockFace: View {
  public enum Kind: Sendable { case circular, rectangular, inline }

  @Environment(\.redactionReasons) private var redactionReasons
  let face: WidgetFace
  let kind: Kind

  public init(face: WidgetFace, kind: Kind) {
    self.face = face
    self.kind = kind
  }

  public var body: some View {
    switch kind {
    case .circular: circular
    case .rectangular: rectangular
    case .inline: Text(verbatim: face.inline).privacySensitive(face.goblin.isPrivate)
    }
  }

  private var circular: some View {
    ZStack {
      AccessoryWidgetBackground()
      if let main = face.main {
        VStack(spacing: -4) {
          Picture(.tool(face.goblin), scale: 0.24).frame(height: 20)
          Text(verbatim: main.value)
            .font(Lettering.font(.bold, size: 19))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 5)
            .privacySensitive(face.goblin.isPrivate)
        }
      } else {
        Picture(.head(face.goblin), scale: 0.36)
      }
    }
    .widgetAccentable()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: face.spoken(isHiding: redactionReasons.contains(.privacy))))
  }

  private var rectangular: some View {
    HStack(spacing: 6) {
      Picture(.head(face.goblin), scale: 0.38)
      VStack(alignment: .leading, spacing: -5) {
        Text(verbatim: face.main.map { ($0.value + " " + $0.label) } ?? face.goblin.shortName)
          .font(Lettering.font(.bold, size: 17))
          .privacySensitive(face.goblin.isPrivate && face.main != nil)
        Text(verbatim: face.line)
          .font(Lettering.font(.semibold, size: 13))
          .opacity(0.8)
      }
      .lineLimit(1)
      .minimumScaleFactor(0.7)
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: face.spoken(isHiding: redactionReasons.contains(.privacy))))
  }
}
