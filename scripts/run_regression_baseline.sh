#!/usr/bin/env bash
set -euo pipefail

PROJECT="${PROJECT:-solo-leveling.xcodeproj}"
SCHEME="${SCHEME:-solo-leveling}"
UNIT_SUITE="${UNIT_SUITE:-solo-levelingTests}"
UI_SUITE="${UI_SUITE:-solo-levelingUITests}"

if [[ -z "${DESTINATION:-}" ]]; then
  if ! simulators="$(xcrun simctl list devices available --json)"; then
    echo "CoreSimulator is unavailable. Check the errors above." >&2
    exit 1
  fi

  device_id="$(python3 -c '
import json
import sys

matches = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    if ".iOS-" not in runtime:
        continue
    version = tuple(map(int, runtime.split(".iOS-")[1].split("-")))
    if version < (26, 2):
        continue
    for device in devices:
        if device["isAvailable"] and device["name"].startswith("iPhone"):
            priority = {"iPhone 17 Pro": 2, "iPhone 16 Pro": 1}.get(device["name"], 0)
            matches.append((version, priority, device["udid"]))
if matches:
    print(max(matches)[2])
' <<< "$simulators")"

  if [[ -z "$device_id" ]]; then
    echo "No available iPhone simulator running iOS 26.2 or later. Set DESTINATION explicitly." >&2
    exit 1
  fi
  DESTINATION="platform=iOS Simulator,id=${device_id}"
fi

arguments=(
  test
  -project "$PROJECT"
  -scheme "$SCHEME"
  -destination "$DESTINATION"
  -enableCodeCoverage "${ENABLE_COVERAGE:-NO}"
)

if [[ "${RUN_UI_TESTS:-0}" == "1" ]]; then
  export_test="${UI_SUITE}/SoloLevelingUITests/testExportProgressPresentsFileExporter"
  import_test="${UI_SUITE}/SoloLevelingUITests/testImportOpensFilePickerAndCanBeCancelled"
  arguments+=(-parallel-testing-enabled NO)
  case "${UI_TEST_SCOPE:-all}" in
    all)
      arguments+=("-only-testing:${UNIT_SUITE}" "-only-testing:${UI_SUITE}")
      ;;
    app)
      arguments+=(
        "-only-testing:${UNIT_SUITE}"
        "-only-testing:${UI_SUITE}"
        "-skip-testing:${export_test}"
        "-skip-testing:${import_test}"
      )
      ;;
    file-picker)
      arguments+=("-only-testing:${export_test}" "-only-testing:${import_test}")
      ;;
    *)
      echo "UI_TEST_SCOPE must be all, app, or file-picker." >&2
      exit 2
      ;;
  esac
else
  arguments+=("-only-testing:${UNIT_SUITE}")
fi

if [[ -n "${RESULT_BUNDLE_PATH:-}" ]]; then
  arguments+=(-resultBundlePath "$RESULT_BUNDLE_PATH")
fi

echo "Running regression tests on ${DESTINATION}"
xcodebuild "${arguments[@]}"
