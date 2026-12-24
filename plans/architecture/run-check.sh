#!/usr/bin/env bash
set -euo pipefail

echo "🏛️  Checking Swift architecture with SwiftLint custom rules..."

if ! command -v swiftlint &> /dev/null; then
    echo "❌ SwiftLint custom rules not found. Install with: brew install swiftlint"
    exit 1
fi

swiftlint lint --strict --config plans/architecture/.swiftlint-architecture.yml

echo "✅ Architecture checks passed!"
