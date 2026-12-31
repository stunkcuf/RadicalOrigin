#!/bin/bash
set -euo pipefail
ROOT="$(pwd)"
out="$ROOT/r93/qa/$1"; mkdir -p "$out"/{data,config}
XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" RO_RECOVERY="$ROOT/recovery76" RO_BRIDGE="$ROOT/recovery76/frozen/deliver/game.pck" RO_PACKS="$ROOT/recovery76/packs" RO_QA_SCRIPT="$ROOT/r93/qa/${2:-retry_fixture.gd}" QA_BINDING="$ROOT/r88/qa/renn_workspace_binding.gd" QA_RUNTIME="$ROOT/r92/qa/host/trial_runtime.gd" QA_CONTRACT="$ROOT/r86/publish/tests/evidence/dir-r17-renn-open-workspace-envelope.json" QA_GLB="$ROOT/r88/intake/extracted/assets/Renn-Open-Workspace-R1-Two-Roof-Slots.glb" QA_SHOTS="$out" timeout 240 godot --headless --path "$ROOT/r92/qa/host" --script "$ROOT/r92/qa/verify.gd" -- --isolated-local-qa >"$out/run.log" 2>&1
