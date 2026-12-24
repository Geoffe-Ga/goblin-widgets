# Tools

| Tool | Used through | Install on a Mac |
| --- | --- | --- |
| swift-format | `./scripts/format.sh` | `brew install swift-format` |
| SwiftLint | `./scripts/lint.sh`, `./scripts/architecture.sh` | `brew install swiftlint` |
| Periphery, for unused code | `./scripts/security.sh` | `brew install periphery` |
| gitleaks and detect-secrets | `pre-commit` | `brew install pre-commit` |
| XcodeGen, pinned | `./scripts/make-project.sh` | Downloaded by the script |

Use the scripts, so that your machine and CI run the same checks. CI runs them in a pinned Swift image and with a pinned SwiftLint.
