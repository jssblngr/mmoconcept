#!/bin/sh
# Close pictures of painted heads and figures: sh tools/looks/shot.sh jobs.json out.png
# jobs.json: {"cols": 5, "cell": 400, "items": [{"id": "human_m", "turn": 205, "pitch": 0,
#   "full": false, "mesh": "body.glb", "picture": "body.png", "relief": "relief.png", "glb": "extra.glb"}]}
# Everything but id is optional; paths are absolute. turn 180 faces the camera. Needs xvfb.
# GODOT is the 4.7.2 editor. Import once first: godot --headless --path game --import
set -eu
here=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1"); out=$(realpath -m "$2")
cd "$here/../../game"
exec xvfb-run -a -s "-screen 0 640x480x24" "${GODOT:-godot}" --audio-driver Dummy --rendering-driver opengl3 -s "$here/shot.gd" -- "$jobs" "$out"
