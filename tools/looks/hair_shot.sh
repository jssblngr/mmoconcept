#!/bin/sh
# Pictures of hairstyles as the game shows them: sh tools/looks/hair_shot.sh jobs.json out.png
# The jobs are described in hair_shot.gd. Import once first; GODOT is the 4.7.2 editor. Needs xvfb.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1"); out=$(realpath -m "$2")
cd "$here/../../game"
exec xvfb-run -a -s "-screen 0 640x480x24" "${GODOT:-godot}" --audio-driver Dummy --rendering-driver opengl3 -s "$here/hair_shot.gd" -- "$jobs" "$out"
