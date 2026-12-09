#!/bin/sh
set -eu

ROOT="${1:-.}"

echo "== Alias and canonicalization symbols =="
rg -n "exerciseProgressKey|canonicalExerciseName|normalizedExerciseName|aliases|displayNames" "$ROOT/solo-leveling/Item.swift" "$ROOT/solo-levelingTests/solo_levelingTests.swift"

echo
echo "== Seeded exercise names =="
rg -n "ExerciseSeed\\(|name:" "$ROOT/solo-leveling/Item.swift"

echo
echo "== Alias regression tests =="
rg -n "exerciseProgressKey|canonicalExerciseName|plannedWeightCanUseProgressRecordedUnderExerciseAlias|DistinctExercise" "$ROOT/solo-levelingTests/solo_levelingTests.swift"
