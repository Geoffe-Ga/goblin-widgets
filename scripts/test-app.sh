#!/usr/bin/env bash
# Builds the app and its widgets, then tests them in the iPhone simulator.
#   scripts/test-app.sh pictures   draws every widget with the real views
#   scripts/test-app.sh app        opens the app on each goblin's page
#   scripts/test-app.sh            both
# The pictures land in out/pictures. Needs a Mac with Xcode, and scripts/make-project.sh first.
set -euo pipefail
cd "$(dirname "$0")/.."
pictures="$PWD/out/pictures"
result="out/result.xcresult"
rm -rf out && mkdir -p "$pictures"

case "${1:-all}" in
  pictures) only=(-only-testing:GoblinLookTests) ;;
  app) only=(-only-testing:GoblinWidgetsUITests) ;;
  all) only=(-only-testing:GoblinLookTests -only-testing:GoblinWidgetsUITests) ;;
  *) echo "Say pictures, app or nothing" >&2; exit 2 ;;
esac

device="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
phones = [d for os, found in sorted(json.load(sys.stdin)["devices"].items()) if "iOS" in os
          for d in found if d["name"].startswith("iPhone")]
print(phones[-1]["udid"])')"
# The first start of a simulator takes minutes, so it happens beside the build.
xcrun simctl boot "$device" 2>/dev/null || true

build() {
  xcodebuild "$@" -project App/GoblinWidgets.xcodeproj -scheme GoblinWidgets \
    -destination "platform=iOS Simulator,id=$device" -derivedDataPath .build/DerivedData \
    CODE_SIGNING_ALLOWED=NO
}

echo "$(date +%T) Building"
build build-for-testing -quiet
echo "$(date +%T) Waiting for the simulator"
xcrun simctl bootstatus "$device" >/dev/null
echo "$(date +%T) Testing"
status=0
TEST_RUNNER_SNAPSHOT_DIR="$pictures" build test-without-building "${only[@]}" \
  -resultBundlePath "$result" -parallel-testing-enabled NO || status=$?
echo "$(date +%T) Done"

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
