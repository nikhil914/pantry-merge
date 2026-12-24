#!/usr/bin/env bash
# Usage: tools/shot.sh <out.png> <level> [steps ...]
# Steps are listed at the top of tools/shot.gd. SHOT_SIZE sets the window, for example 1080x2400.
# Time runs at 60 steps a second however slow the machine is, so waitN always lands on the same moment.
# Runs with an empty save of its own, so it neither reads nor changes yours.
set -euo pipefail
out=$(realpath -m "$1"); shift
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
SIZE=${SHOT_SIZE:-540x960}
id="_shot_$$"
data=$(mktemp -d)
trap 'rm -rf "$id".* "$data"' EXIT
cp tools/shot.gd "$id.gd"
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://%s.gd" id="1"]\n\n[node name="Shot" type="Node"]\nscript = ExtResource("1")\n' "$id" > "$id.tscn"
XDG_DATA_HOME="$data" timeout 120 xvfb-run -a -s "-screen 0 ${SIZE}x24" "$GODOT" --path . --rendering-driver opengl3 --fixed-fps 60 --resolution "$SIZE" "res://$id.tscn" -- "$out" "$@" 2>&1 | grep -E "ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0" || true
