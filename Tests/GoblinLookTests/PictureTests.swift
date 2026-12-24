import CoreGraphics
import Foundation
import GoblinCore
import SwiftUI
import Testing
import UniformTypeIdentifiers
import WidgetKit

@testable import GoblinLook

#if canImport(UIKit)
  import ImageIO
  import UIKit

  /// Draws every widget with the real views. With SNAPSHOT_DIR set, the pictures are kept there.
  @MainActor
  @Suite("The widgets, drawn")
  struct PictureTests {
    struct Shot: Sendable, CustomTestStringConvertible {
      var goblin: Goblin
      var kind: SceneGeometry.Kind
      var night: Bool
      var isPicture = false
      var testDescription: String {
        "\(goblin.rawValue)-\(kind)-\(night ? "night" : "day")\(isPicture ? "-picture" : "")"
      }

      var size: CGSize {
        switch kind {
        case .small: CGSize(width: 158, height: 158)
        case .medium: CGSize(width: 338, height: 158)
        case .large: CGSize(width: 338, height: 354)
        }
      }
    }

    nonisolated static let shots: [Shot] = Goblin.allCases.flatMap { goblin in
      [SceneGeometry.Kind.small, .medium, .large].flatMap { kind in
        [Shot(goblin: goblin, kind: kind, night: false), Shot(goblin: goblin, kind: kind, night: true)]
      } + [Shot(goblin: goblin, kind: .medium, night: false, isPicture: true)]
    }

    private func sampleFace(_ goblin: Goblin, isPicture: Bool = false) -> WidgetFace {
      .make(
        goblin: goblin,
        source: .connected(Reading(dashboard: .sample(goblin), fetchedAt: .now)),
        showsNumbers: !isPicture,
        now: .now,
        calendar: .current
      )
    }

    private func draw(_ view: some View, name: String) throws -> CGImage {
      let renderer = ImageRenderer(content: view)
      renderer.scale = 3
      let image = try #require(renderer.cgImage)
      if let folder = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"] {
        let url = URL(filePath: folder).appending(path: name + ".png") as CFURL
        let file = try #require(CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file, image, nil)
        #expect(CGImageDestinationFinalize(file))
      }
      return image
    }

    /// The colors at a grid of points, row by row.
    private func pixels(of image: CGImage, side: Int = 64) throws -> [UInt32] {
      var pixels = [UInt32](repeating: 0, count: side * side)
      try pixels.withUnsafeMutableBytes { bytes in
        let context = try #require(
          CGContext(
            data: bytes.baseAddress,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
        )
        context.interpolationQuality = .none
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
      }
      return pixels
    }

    private func colors(of image: CGImage) throws -> Set<UInt32> { try Set(pixels(of: image)) }

    @Test("Every size draws, by day and at night", arguments: shots)
    func home(shot: Shot) throws {
      let face = sampleFace(shot.goblin, isPicture: shot.isPicture)
      let view = HomeFace(face: face, kind: shot.kind)
        .background { HomeBackground(face: face, kind: shot.kind) }
        .frame(width: shot.size.width, height: shot.size.height)
        .environment(\.colorScheme, shot.night ? .dark : .light)
      let image = try draw(view, name: shot.testDescription)
      #expect(image.width == Int(shot.size.width * 3) && image.height == Int(shot.size.height * 3))
      // Sky, hill, border, bubble, skin, ink and the edges between them. A blank picture has one.
      #expect(try colors(of: image).count > 12)
    }

    @Test("A tinted Home Screen keeps the number readable", arguments: Goblin.allCases)
    func tinted(goblin: Goblin) throws {
      // iOS swaps every color for its own there, and only opacity is left. So opacity is compared.
      func opacity(_ face: WidgetFace, name: String) throws -> [UInt32] {
        let view = HomeFace(face: face, kind: .medium)
          .frame(width: 338, height: 158)
          .environment(\.colorScheme, .dark)
          .environment(\.widgetRenderingMode, .accented)
        return try pixels(of: draw(view, name: name), side: 256).map { $0 >> 24 }
      }
      let face = sampleFace(goblin)
      var blank = face
      blank.main?.value = ""
      // A number that melts into its bubble leaves the opacity as it is without one.
      let with = try opacity(face, name: "\(goblin.rawValue)-tinted")
      let without = try opacity(blank, name: "\(goblin.rawValue)-tinted-blank")
      #expect(zip(with, without).count { $0 > $1 + 128 } > 60)
    }

    @Test("The Lock Screen shapes draw", arguments: Goblin.allCases)
    func lock(goblin: Goblin) throws {
      let shown = Detail.automatic.showsNumbers(for: goblin, onLockScreen: true)
      let face = sampleFace(goblin, isPicture: !shown)
      let view = HStack(spacing: 16) {
        LockFace(face: face, kind: .circular).frame(width: 72, height: 72)
        LockFace(face: face, kind: .rectangular).frame(width: 160, height: 72)
      }
      .padding(12)
      .foregroundStyle(.white)
      .environment(\.colorScheme, .dark)
      .environment(\.widgetRenderingMode, .vibrant)
      .background(Color(white: 0.3))
      #expect(try colors(of: draw(view, name: "\(goblin.rawValue)-lock")).count > 4)
    }

    @Test("Every drawing is in the catalog")
    func catalog() {
      let drawings = Goblin.allCases.flatMap { [Drawing.head($0), .tool($0)] } + Glyph.allCases.map(Drawing.glyph)
      for drawing in drawings {
        #expect(UIImage(named: drawing.name, in: Bundle.lookResources, with: nil) != nil, "\(drawing.name)")
      }
    }

    @Test("Baloo 2 is there in both weights")
    func lettering() {
      #expect(Lettering.isRegistered)
      for weight in Lettering.Weight.allCases {
        #expect(UIFont(name: weight.rawValue, size: 12) != nil)
      }
    }
  }
#endif
