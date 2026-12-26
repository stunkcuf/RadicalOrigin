#!/bin/bash
set -eu
cd /workspace/scratch/b9ce0c3de654
surface=$1; suite=$2; prefix=$3; shift 3
d=$(mktemp -d /tmp/"$prefix"-qa-"$surface"-XXXX)
export XDG_DATA_HOME="$d" XDG_CONFIG_HOME="$d" XDG_CACHE_HOME="$d"
root=$PWD
script="$root/source3246-work/game/tests/${suite}_qa.gd"
if [[ $surface == source ]]; then
 godot --headless --path source3246-work/game --script "$script" -- --isolated-local-qa "$@"
elif [[ $surface == native ]]; then
 godot --headless --path release3246/harness --script "$root/release3246/scripts/pack_runner.gd" -- "$root/release3246/native.pck" "$script" --isolated-local-qa "$@"
else
 godot --headless --path release3246/harness --script "$root/release3246/scripts/bridge_runner.gd" -- "$root/release3245/native.pck" "$root/release3246/bridge/game.pck" "$script" --isolated-local-qa "$@"
fi > "release3246/logs/$surface-$suite.log" 2>&1
