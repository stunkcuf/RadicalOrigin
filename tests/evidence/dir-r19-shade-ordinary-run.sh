#!/bin/bash
set -euo pipefail
ROOT="$(pwd)"
for case in "$@"; do
 out="$ROOT/r91/qa/$case"; mkdir -p "$out"/{data,config}
 env XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" RO_RECOVERY="$ROOT/recovery76" RO_BRIDGE="$ROOT/recovery76/frozen/deliver/game.pck" RO_PACKS="$ROOT/recovery76/packs" RO_QA_SCRIPT="$ROOT/r91/publish/tests/evidence/dir-r19-shade-ordinary-fixture.gd" QA_ORDINARY_SCRIPT="$ROOT/r91/publish/tests/evidence/dir-r19-shade-ordinary-driver.gd" QA_RUNTIME="$ROOT/r91/qa/trial_runtime.gd" QA_CASE="$case" QA_SHOTS="$out" timeout 240 godot --headless --path "$ROOT/r91/qa/host" --script "$ROOT/r91/qa/mount.gd" -- --isolated-local-qa >"$out/run.log" 2>&1
done
