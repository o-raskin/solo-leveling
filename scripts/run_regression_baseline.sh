#!/usr/bin/env bash
set -euo pipefail

PROJECT="${PROJECT:-solo-leveling.xcodeproj}"
SCHEME="${SCHEME:-solo-leveling}"
UNIT_SUITE="${UNIT_SUITE:-solo-levelingTests}"
UI_SUITE="${UI_SUITE:-solo-levelingUITests}"

if [[ -z "${DESTINATION:-}" ]]; then
  if xcrun simctl list devices available | grep -q "iPhone 17 Pro"; then
    DESTINATION="platform=iOS Simulator,name=iPhone 17 Pro"
  elif xcrun simctl list devices available | grep -q "iPhone 16 Pro"; then
    DESTINATION="platform=iOS Simulator,name=iPhone 16 Pro"
  else
    DEVICE_NAME="$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ { name=$1; sub(/^[[:space:]]*/, "", name); sub(/[[:space:]]*$/, "", name); print name; exit }')"
    if [[ -z "${DEVICE_NAME}" ]]; then
      echo "No available iPhone simulator found. Set DESTINATION explicitly." >&2
      exit 1
    fi
    DESTINATION="platform=iOS Simulator,name=${DEVICE_NAME}"
  fi
fi

echo "Running unit regression suite on ${DESTINATION}"
xcodebuild test \
  -project "${PROJECT}" \
  -scheme "${SCHEME}" \
  -destination "${DESTINATION}" \
  -only-testing:"${UNIT_SUITE}"

if [[ "${RUN_UI_TESTS:-0}" == "1" ]]; then
  echo "Running UI regression suite on ${DESTINATION}"
  xcodebuild test \
    -project "${PROJECT}" \
    -scheme "${SCHEME}" \
    -destination "${DESTINATION}" \
    -only-testing:"${UI_SUITE}"
fi
