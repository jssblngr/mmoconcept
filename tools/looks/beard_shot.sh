#!/bin/sh
# Beards as the game wears them: GODOT=<4.7.2 editor> sh tools/looks/beard_shot.sh <jobs.json> <out.png>. The jobs are described in beard_shot.gd.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1"); out=$(realpath -m "$2")
run=""; [ -n "${DISPLAY:-}" ] || run="xvfb-run -a"
cd "$here/../../game"
XDG_DATA_HOME=$(mktemp -d) $run "${GODOT:-godot}" --audio-driver Dummy --rendering-driver opengl3 -s ../tools/looks/beard_shot.gd -- "$jobs" "$out"
