#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
python3 city/generate.py
python3 city/playable.py
python3 tests/visibility_policy.py
godot --version | grep -F "$(cat .godot-version).stable"
run_godot() {
  godot --headless --path game "$@" 2>&1 | tee /tmp/petersburg-godot.log
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|Failed to load|Parse Error' /tmp/petersburg-godot.log; then exit 1; fi
}
run_godot --import
for script in game/scripts/*.gd; do
  run_godot --check-only --script "${script#game/}"
done
run_godot --quit-after 5
run_godot --script ../tests/promenade.gd
run_godot --script ../tests/promenade.gd -- vo
run_godot --script ../tests/promenade.gd -- route
run_godot --fixed-fps 60 --script ../tests/island.gd
run_godot --fixed-fps 60 --script ../tests/neva.gd
run_godot --fixed-fps 60 --script ../tests/neva.gd -- island-walk
run_godot --fixed-fps 60 --script ../tests/motoring.gd
run_godot --fixed-fps 60 --script ../tests/touch_controls.gd
run_godot --script ../tests/walk.gd
run_godot --fixed-fps 60 --script ../tests/district.gd
grep -q "PASS walk from Singer to landing" /tmp/petersburg-godot.log
run_godot --fixed-fps 60 --script ../tests/passages.gd
run_godot --fixed-fps 60 --script ../tests/passages.gd -- vo
run_godot --script ../tests/play.gd
grep -q 'PASS arch' /tmp/petersburg-godot.log
run_godot --script ../tests/camera.gd
grep -q "PASS ortho shadows" /tmp/petersburg-godot.log
run_godot --export-release Web ../build/index.html
for ext in wasm js pck html; do test -s "build/index.$ext"; done
cp docs/citizens/SOURCES.md docs/citizens/*license.txt build/
cp game/assets/transport/modelt.LICENSE.md build/
