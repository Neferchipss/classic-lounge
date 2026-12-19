#!/bin/bash
# Full automated check on PC. Usage: bash tools/run_tests.sh
cd "$(dirname "$0")/.."; G="${GODOT:-/c/Users/Taha/Downloads/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe}"
rm -rf tests/shots; mkdir -p tests/shots; S="$(cygpath -m "$PWD")/tests/shots"
"$G" --audio-driver Dummy --xr-mode off --path . -- --bot "--shots=$S" > tests/guest.log 2>&1 &
wait; "$G" --audio-driver Dummy --xr-mode off --path . -- --bot --twice > tests/twice.log 2>&1
"$G" --audio-driver Dummy --xr-mode off --path . -- --bot=passive > tests/passive.log 2>&1
"$G" --audio-driver Dummy --path . -- --bot=keys > tests/keys.log 2>&1
grep -cE "ERROR|WARNING" tests/*.log; echo TESTS_FINISHED
