#!/usr/bin/env bash
# scripts/test.sh - Run Swift tests
# Usage: ./scripts/test.sh [--coverage] [--verbose] [--help]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

COVERAGE=false
VERBOSE=false
THRESHOLD=90

while [[ $# -gt 0 ]]; do
    case $1 in
        --coverage)
            COVERAGE=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        --help)
            cat << EOF
Usage: $(basename "$0") [OPTIONS]

Run Swift tests (XCTest via swift test).

OPTIONS:
    --coverage  Enforce >=${THRESHOLD}% line coverage via llvm-cov data
    --verbose   Show detailed output
    --help      Display this help message

EXIT CODES:
    0           All tests passed (and coverage met, with --coverage)
    1           Test failures or coverage below threshold
EOF
            exit 0
            ;;
        *)
            echo "Error: Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

cd "$PROJECT_ROOT"

if $VERBOSE; then
    set -x
fi

echo "=== Running Tests (swift test) ==="

swift test --enable-code-coverage --filter GoblinCoreTests || { echo "✗ Tests failed" >&2; exit 1; }

if $COVERAGE; then
    # swift test emits llvm-cov export JSON; --show-codecov-path points
    # at it without re-running the suite.
    CODECOV_JSON="$(swift test --show-codecov-path)"
    python3 - "$CODECOV_JSON" "$THRESHOLD" << 'PYEOF' || exit 1
import json
import sys

path, threshold = sys.argv[1], float(sys.argv[2])
with open(path, encoding="utf-8") as handle:
    files = json.load(handle)["data"][0]["files"]
# GoblinCore holds the logic, and these tests are its gate. The drawings and the
# Keychain need iOS: scripts/test-app.sh runs those in the simulator.
lines = [f["summary"]["lines"] for f in files if "/Sources/GoblinCore/" in f["filename"]]
percent = 100 * sum(n["covered"] for n in lines) / sum(n["count"] for n in lines)
print(f"GoblinCore line coverage: {percent:.2f}% (threshold: {threshold:.0f}%)")
sys.exit(0 if percent >= threshold else 1)
PYEOF
fi

echo "✓ Tests passed"
exit 0
