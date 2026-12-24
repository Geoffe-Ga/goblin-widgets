// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [
  .swiftLanguageMode(.v6),
  .enableUpcomingFeature("ExistentialAny"),
  .enableUpcomingFeature("MemberImportVisibility"),
]

var products: [Product] = [.library(name: "GoblinCore", targets: ["GoblinCore"])]
var targets: [Target] = [
  // Rules, data and sign-in with no Apple UI framework, so the tests also run on Linux.
  .target(name: "GoblinCore", swiftSettings: strict),
  .testTarget(
    name: "GoblinCoreTests",
    dependencies: ["GoblinCore"],
    // The dashboards' own samples, so that both sides agree on the words.
    resources: [.copy("Resources/samples.json")],
    swiftSettings: strict
  ),
]

#if os(macOS)
  products += [
    .library(name: "GoblinLook", targets: ["GoblinLook"]),
    .library(name: "GoblinLive", targets: ["GoblinLive"]),
  ]
  targets += [
    // The drawings, the lettering and every widget layout.
    .target(
      name: "GoblinLook",
      dependencies: ["GoblinCore"],
      resources: [.process("Resources")],
      swiftSettings: strict
    ),
    // The Keychain, the App Group and URLSession behind GoblinCore's protocols.
    .target(name: "GoblinLive", dependencies: ["GoblinCore"], swiftSettings: strict),
    .testTarget(
      name: "GoblinLookTests",
      dependencies: ["GoblinCore", "GoblinLook"],
      swiftSettings: strict
    ),
  ]
#endif

let package = Package(
  name: "GoblinKit",
  platforms: [.iOS("26.0"), .macOS("26.0")],
  products: products,
  targets: targets
)
