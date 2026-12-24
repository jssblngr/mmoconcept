#!/bin/sh
# Residents close up, as the game draws them: sh tools/looks/npc_shot.sh jobs.json out.png
# npc_shot.gd says what a job may hold. Needs xvfb, and GODOT if the 4.7.2 editor isn't on PATH.
# Import once first: godot --headless --path game --import
set -eu
here=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1"); out=$(realpath -m "$2")
cd "$here/../../game"
XDG_DATA_HOME=$(mktemp -d /tmp/npc.XXXXXXXX); export XDG_DATA_HOME
exec xvfb-run -a -s "-screen 0 640x480x24" "${GODOT:-godot}" --audio-driver Dummy --rendering-driver opengl3 -s "$here/npc_shot.gd" -- "$jobs" "$out"
