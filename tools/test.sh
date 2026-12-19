#!/usr/bin/env bash
# Supply an APK path to test the resources and compiled scripts that shipped.
set -euo pipefail
cd "$(dirname "$0")/.."
test_dir=$(mktemp -d)
export XDG_DATA_HOME="$test_dir"
export XDG_CONFIG_HOME="$test_dir/config"
if [[ $# == 1 ]]; then
    unzip -q "$1" 'assets/*' -d "$test_dir"
    (cd "$test_dir/assets" && zip -qr ../game.zip .)
    project=(--main-pack "$test_dir/game.zip")
else
    project=(--path game)
    godot --headless "${project[@]}" --import 2>&1 | tee "$test_dir/import.log"
fi
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/smoke.gd" 2>&1 | tee "$test_dir/check.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir"/*.log; then
    exit 1
fi
grep -q 'AfterFallZ checks complete: 0 failed' "$test_dir/check.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/streaming.gd" 2>&1 | tee "$test_dir/sweep.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/sweep.log"; then
    exit 1
fi
grep -q 'District sweep complete' "$test_dir/sweep.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/encounters.gd" 2>&1 | tee "$test_dir/encounters.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/encounters.log"; then
    exit 1
fi
grep -q 'Encounter checks complete: 0 failed' "$test_dir/encounters.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/crafting.gd" 2>&1 | tee "$test_dir/crafting.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/crafting.log"; then
    exit 1
fi
grep -q 'Crafting checks complete: 0 failed' "$test_dir/crafting.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/vehicles.gd" 2>&1 | tee "$test_dir/vehicles.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/vehicles.log"; then
    exit 1
fi
grep -q 'Vehicle checks complete: 0 failed' "$test_dir/vehicles.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/homes.gd" 2>&1 | tee "$test_dir/homes.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/homes.log"; then
    exit 1
fi
grep -q 'Homestead checks complete: 0 failed' "$test_dir/homes.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/renewal.gd" 2>&1 | tee "$test_dir/renewal.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/renewal.log"; then
    exit 1
fi
grep -q 'Renewal checks complete: 0 failed' "$test_dir/renewal.log"
timeout 90 godot --headless "${project[@]}" --fixed-fps 60 --script "$PWD/tests/forest_drive.gd" 2>&1 | tee "$test_dir/forest_drive.log"
if grep -E '^(SCRIPT |SHADER )?ERROR:|^FAIL:' "$test_dir/forest_drive.log"; then
    exit 1
fi
grep -q 'PASS: Keep third gear on the forest trail' "$test_dir/forest_drive.log"
