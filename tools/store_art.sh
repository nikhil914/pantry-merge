#!/usr/bin/env bash
# Redraws the launcher icons (icon/) and the Play Store graphics and screenshots (docs/store/).
# Uses a throwaway save, so your own desktop progress is untouched. Usage: tools/store_art.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
data=$(mktemp -d)
trap 'rm -rf "$data" _art.gd _art.gd.uid _art.tscn' EXIT
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
cp tools/store_art.gd _art.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_art.gd" id="1"]\n\n[node name="Art" type="Node"]\nscript = ExtResource("1")\n' > _art.tscn
XDG_DATA_HOME="$data" timeout 180 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1080x1920 res://_art.tscn 2>&1 | grep -E "ERROR|WARN|at:" | grep -v -E "V-Sync|audio drivers|status < 0" || true
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
