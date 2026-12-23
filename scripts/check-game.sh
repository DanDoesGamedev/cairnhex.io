#!/usr/bin/env bash
# Imports the project, runs the tests, then runs the main scene and fails on any engine error.
# Usage: scripts/check-game.sh   (set GODOT to use a specific binary)
set -euo pipefail
godot=${GODOT:-godot}
"$godot" --headless --import
"$godot" --headless -s tests/run_tests.gd
log=$("$godot" --headless --path . --quit-after 60 -- --seed=42 --dev=1 2>&1)
if grep -E 'ERROR' <<<"$log"; then
  echo "main scene: errors above"
  exit 1
fi
echo "main scene OK"
