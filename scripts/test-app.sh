#!/usr/bin/env bash
# Builds the app and its widgets, draws every widget, and opens the app in the iPhone simulator.
# The pictures land in out/pictures. Needs a Mac with Xcode, and scripts/make-project.sh first.
set -euo pipefail
cd "$(dirname "$0")/.."
pictures="$PWD/out/pictures"
result="out/result.xcresult"
rm -rf out && mkdir -p "$pictures"

device="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
phones = [d for os, found in sorted(json.load(sys.stdin)["devices"].items()) if "iOS" in os
          for d in found if d["name"].startswith("iPhone")]
print(phones[-1]["udid"])')"

status=0
TEST_RUNNER_SNAPSHOT_DIR="$pictures" xcodebuild test \
  -project App/GoblinWidgets.xcodeproj -scheme GoblinWidgets \
  -destination "platform=iOS Simulator,id=$device" \
  -derivedDataPath .build/DerivedData -resultBundlePath "$result" \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO -quiet || status=$?

if [[ -d "$result" ]]; then
  xcrun xcresulttool export attachments --path "$result" --output-path out/attachments || true
  python3 - "$pictures" <<'PY' || true
import json, pathlib, shutil, sys
source = pathlib.Path("out/attachments")
for test in json.loads((source / "manifest.json").read_text()):
    for item in test.get("attachments", []):
        name = item["suggestedHumanReadableName"].split("_")[0]
        shutil.copy(source / item["exportedFileName"], pathlib.Path(sys.argv[1]) / f"{name}.png")
PY
fi
find "$pictures" -name "*.png" | wc -l
exit "$status"
