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
  pictures) only=(-only-testing:GoblinLookTests) least=80 ;;
  app) only=(-only-testing:GoblinWidgetsUITests) least=8 ;;
  all) only=(-only-testing:GoblinLookTests -only-testing:GoblinWidgetsUITests) least=88 ;;
  *) echo "Say pictures, app or nothing" >&2; exit 2 ;;
esac

device="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
phones = [d for os, found in sorted(json.load(sys.stdin)["devices"].items()) if "iOS" in os
          for d in found if d["name"].startswith("iPhone")]
print(phones[-1]["udid"])')"
destination="platform=iOS Simulator,id=$device"

echo "$(date +%T) Building"
xcodebuild build-for-testing -quiet -project App/GoblinWidgets.xcodeproj -scheme GoblinWidgets \
  -destination "$destination" -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO

# Not beside the build: a small CI Mac runs out of memory with both, and takes five times as long.
echo "$(date +%T) Starting the simulator"
xcrun simctl boot "$device" 2>/dev/null || true
xcrun simctl bootstatus "$device" >/dev/null

# From the products alone, so that Xcode doesn't open the project and its package again.
echo "$(date +%T) Testing"
products="$(find .build/DerivedData/Build/Products -maxdepth 1 -name "*.xctestrun" | head -n 1)"
[[ -n "$products" ]] || { echo "The build left no test products" >&2; exit 1; }
status=0
TEST_RUNNER_SNAPSHOT_DIR="$pictures" xcodebuild test-without-building -xctestrun "$products" \
  "${only[@]}" -destination "$destination" -resultBundlePath "$result" \
  -parallel-testing-enabled NO || status=$?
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
count="$(find "$pictures" -name "*.png" | wc -l | tr -d ' ')"
echo "$count pictures"
# A run that found no tests passes too, so the pictures have to be there.
if [[ "$status" -eq 0 && "$count" -lt "$least" ]]; then
  echo "Expected at least $least pictures" >&2
  exit 1
fi
exit "$status"
