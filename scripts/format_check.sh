#!/usr/bin/env bash
set -euo pipefail

if ! command -v swiftformat >/dev/null 2>&1; then
  echo "SwiftFormat is not installed. Install it with: brew install swiftformat" >&2
  exit 127
fi

swiftformat --lint --config .swiftformat \
  solo-leveling \
  solo-levelingTests \
  solo-levelingUITests \
  RestTimerLiveActivityExtension \
  Shared

