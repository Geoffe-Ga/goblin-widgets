# goblin-widgets

Goblin Widgets - A quality-controlled Swift watchOS project generated with
Start Green Stay Green.

## Description

This Swift scaffold is a quality-controlled watchOS project. The following
are generated today:

- ✅ Apple Watch (watchOS) app target built with SwiftUI
- ✅ Swift Package Manager manifest (Package.swift)
- ✅ XCTest test target
- ✅ Code quality tools (SwiftLint + swift-format, configured in .swiftlint.yml)
- ✅ Pre-commit hooks (format, lint, secret scanning via gitleaks)
- ✅ Quality scripts (./scripts/check-all.sh with a 90%+ coverage gate)
- ✅ Security & dead-code scanning (Periphery via ./scripts/security.sh)
- ✅ Architecture enforcement (SwiftLint custom rules)
- ✅ CI/CD pipeline (.github/workflows/ci.yml — macOS runners, quality
  job with the ≥90% llvm-cov coverage gate, Swift 5.9, 5.10, and 6.0
  test matrix, watchOS-simulator build-and-test job)
- ✅ This README

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd goblin-widgets

# Resolve package dependencies
swift package resolve

# Install the quality toolchain (Homebrew)
brew install swiftlint swift-format periphery

# Install the pre-commit hooks
pre-commit install
```

## Usage

Build and run the watchOS Hello World app:

```bash
swift build
```

Open the package in Xcode to run the SwiftUI app on the Apple Watch
simulator:

```bash
open Package.swift
```

Expected output (in the watchOS app UI):
```
Hello from goblin-widgets!
```

## Development

### Building and Testing

```bash
# Build the package
swift build

# Run all tests
swift test

# Run tests with code coverage
swift test --enable-code-coverage

# Run every quality gate (format, lint, tests + coverage, security)
./scripts/check-all.sh
```

> **Note:** CI runs these same gates on every push and pull request via
> the generated GitHub Actions pipeline (see *Quality Tools* below).

### Quality Tools

This scaffold currently includes:

- **XCTest**: Built-in testing framework
- **Swift Package Manager**: Dependency management and build tooling
- **SwiftLint**: Linting with cyclomatic complexity ≤10 (.swiftlint.yml)
- **swift-format**: Code formatting (./scripts/format.sh)
- **Periphery**: Dead-code detection (./scripts/security.sh)
- **Pre-commit hooks**: swift-format, SwiftLint, gitleaks, detect-secrets
- **Architecture rules**: SwiftLint custom rules (plans/architecture/)
- **CI pipeline**: GitHub Actions (.github/workflows/ci.yml) on macOS
  runners — quality job (swift-format, SwiftLint, gitleaks, ≥90%
  llvm-cov coverage gate), tests on Swift 5.9, 5.10, and 6.0, and a
  watchOS-simulator build-and-test job

### Project Structure

```
goblin-widgets/
├── Sources/             # Swift source code (watchOS app target)
│   └── goblin_widgets/
│       ├── GoblinWidgetsApp.swift  # SwiftUI @main App entry
│       └── ContentView.swift     # SwiftUI watchOS view
├── Tests/               # XCTest test target
└── Package.swift        # Swift Package Manager manifest
```

### Testing

```bash
# Run all tests
swift test

# Run tests with code coverage
swift test --enable-code-coverage

# Run a specific test
swift test --filter TestName
```

### Code Quality

This scaffold is a MAXIMUM QUALITY Swift project. Today it provides:

- **Type Safety**: 100% compile-time type checking (inherent to Swift)
- **XCTest test target**: ready for you to add tests
- **Coverage gate**: ./scripts/test.sh --coverage enforces ≥90% line coverage
- **Complexity gate**: SwiftLint errors on cyclomatic complexity >10
- **Formatting & linting**: swift-format and SwiftLint, locally and in
  pre-commit
- **CI enforcement**: every gate above also runs in GitHub Actions on
  every push and pull request, across the Swift 5.9/5.10/6.0 matrix

## License

MIT License

## Attribution

Generated with [Start Green Stay Green](https://github.com/Geoffe-Ga/start_green_stay_green)
- Maximum quality Swift watchOS projects from day one.
