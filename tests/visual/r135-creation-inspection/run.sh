#!/usr/bin/env bash
# Isolated source fixture only; no live, saved-game, network, intro or release operations.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
evidence="$here/../../evidence"
result="$(realpath -m "${1:-./creation-inspection-qa.json}")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p r135/{base/game,work/game,fixture}
ref=71f72bc92c049fb449dde4297ee5466fb06b0524
while read -r sha f; do
  mkdir -p "r135/base/$(dirname "$f")"
  curl --fail --silent --show-error --max-time 60 "https://raw.githubusercontent.com/stunkcuf/RadicalOrigin/$ref/$f" -o "r135/base/$f"
done < "$here/base.sha256"
(cd r135/base; sha256sum -c "$here/base.sha256")
printf '%s  %s\n' 1a8c487eda12efa0e3ca57d2016ddab9af5e42a3f4ca3e97144e4d5bfdade9ab "$evidence/dir-r35-creation-inspection.patch" | sha256sum -c
cp r135/base/game/{eldryth_title,trial_runtime}.gd r135/work/game/
(cd r135/work; patch --fuzz=0 -p1 < "$evidence/dir-r35-creation-inspection.patch")
python "$here/build_fixture.py"
cp "$here/qa.gd" r135/fixture/
export XDG_DATA_HOME="$tmp/data"
godot --version
godot --headless --path r135/fixture --editor --import --quit
godot --headless --path r135/fixture --script qa.gd
cp "$XDG_DATA_HOME/godot/app_userdata/Isolated creation inspection source fixture/qa.json" "$result"
