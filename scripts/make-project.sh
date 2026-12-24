#!/usr/bin/env bash
# Makes App/GoblinWidgets.xcodeproj from App/project.yml with a pinned XcodeGen. Needs a Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
version="2.47.0"
sha256="6ef12a3ef5327c2c713397f46d9160550f8b1cdc5c925cd884d65c77c9f696cd"
tool=".build/xcodegen-$version"
if [[ ! -x "$tool/xcodegen/bin/xcodegen" ]]; then
  mkdir -p "$tool"
  curl --fail --silent --show-error --location --output "$tool/xcodegen.zip" \
    "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
  echo "$sha256  $tool/xcodegen.zip" | shasum --algorithm 256 --check -
  unzip -q "$tool/xcodegen.zip" -d "$tool"
fi
"$tool/xcodegen/bin/xcodegen" generate --spec App/project.yml
