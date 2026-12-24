#!/usr/bin/env bash
# scripts/architecture.sh - Check the module boundaries
# Usage: ./scripts/architecture.sh [--verbose] [--help]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [[ "${1:-}" == "--help" ]]; then
    echo "Usage: $(basename "$0") [--verbose] - fails if a module imports one that it must not."
    exit 0
fi

cd "$PROJECT_ROOT"
exec ./plans/architecture/run-check.sh
