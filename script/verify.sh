#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
mkdir -p artifacts
swift test -c release > artifacts/core-tests.log 2>&1
./script/build.sh > artifacts/build.log 2>&1
codesign --verify --strict dist/ThreeBodyPreview.app
codesign --verify --strict dist/ThreeBody.saver
rm -f artifacts/lifecycle.log
open -W -n "$ROOT/dist/ThreeBodyPreview.app" --args --lifecycle-test --log "$ROOT/artifacts/lifecycle.log"
[[ "$(grep -c 'PASS' artifacts/lifecycle.log)" == 20 ]]
snapshot() {
  local name="$1" size="$2"
  shift 2
  local path="$ROOT/artifacts/$name.png"
  rm -f "$path"
  open -W -n "$ROOT/dist/ThreeBodyPreview.app" --args "$@" --seed 42 --size "$size" --snapshot "$path"
  [[ -s "$path" ]]
}
for SIZE in 320x200 1920x1080 2520x1080; do
  snapshot "frame-$SIZE" "$SIZE" --preset eight --time 12
done
for MODE in cinematic fabric; do
  snapshot "dragonfly-$MODE" 960x600 --preset dragonfly --mode "$MODE" --time 48
done
if cmp -s artifacts/dragonfly-{cinematic,fabric}.png; then
  echo "Visual modes produced identical captures" >&2
  exit 1
fi
snapshot new-year 1080x1350 --preset new-year
snapshot new-year-moving 1080x1350 --preset new-year --time 12
if cmp -s artifacts/new-year{,-moving}.png; then
  echo "New Year did not animate" >&2
  exit 1
fi
printf 'Core tests, signatures, 20 saver lifecycle cycles, 3 frame sizes, both visual modes and New Year passed.\n'
