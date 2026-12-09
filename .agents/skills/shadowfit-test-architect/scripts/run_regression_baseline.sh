#!/bin/sh
set -eu

ROOT="${1:-.}"
cd "$ROOT"

exec scripts/run_regression_baseline.sh
