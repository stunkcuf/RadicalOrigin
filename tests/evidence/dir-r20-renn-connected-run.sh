#!/bin/bash
set -euo pipefail
ROOT="$(pwd)"
out="$ROOT/r94/qa/${1:-run}";mkdir -p "$out"/{data,config}
XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" RO_RECOVERY="$ROOT/recovery76" RO_BRIDGE="$ROOT/recovery76/frozen/deliver/game.pck" RO_PACKS="$ROOT/recovery76/packs" RO_QA_SCRIPT="$ROOT/r94/qa/probe.gd" QA_BINDING="$ROOT/r88/qa/renn_workspace_binding.gd" QA_RUNTIME="$ROOT/r92/qa/host/trial_runtime.gd" QA_CONTRACT="$ROOT/r86/publish/tests/evidence/dir-r17-renn-open-workspace-envelope.json" QA_GLB="$ROOT/r88/intake/extracted/assets/Renn-Open-Workspace-R1-Two-Roof-Slots.glb" QA_ROLE_GLB="$ROOT/renn/deliver/Artificer-Renn-Articulation-R1-HOLD.glb" QA_SHOTS="$out" timeout 180 godot --headless --path "$ROOT/r92/qa/host" --script "$ROOT/r92/qa/verify.gd" -- --isolated-local-qa >"$out/run.log" 2>&1
