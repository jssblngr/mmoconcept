#!/bin/sh
# Pictures of new faces on the painted body: sh tools/looks/face_shot.sh jobs.json out.png (see face_shot.gd)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1"); out=$(realpath -m "$2")
cd "$here/../../game"
exec xvfb-run -a -s "-screen 0 640x480x24" "${GODOT:-godot}" --audio-driver Dummy --rendering-driver opengl3 -s "$here/face_shot.gd" -- "$jobs" "$out"
