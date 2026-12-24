# Module boundaries

SwiftLint custom rules in [.swiftlint-architecture.yml](.swiftlint-architecture.yml) keep the three modules apart.

| Module | Holds | May not import |
| --- | --- | --- |
| GoblinCore | What a widget shows, the server calls, the sign-in rules | Anything but Foundation |
| GoblinLook | Drawings, lettering, layouts | GoblinLive, or `URLSession` |
| GoblinLive | Keychain, App Group, network | GoblinLook, SwiftUI, WidgetKit |

Run `./scripts/architecture.sh`. It is part of `./scripts/check-all.sh`, and so of CI. The rules read `import` lines, so they see direct imports only.
