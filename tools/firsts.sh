#!/bin/sh
# What still has to be worked out the first time somebody walks into the hive (docs/playtesting.md, 0.64).
#   sh tools/firsts.sh [mouth|crack] [bare]
# Linux with Mesa only: its driver writes down every program it makes. Nothing is remembered between runs.
# Metres are from the line: at the mouth itself there should be next to none.
cd "$(dirname "$0")/../game" || exit 1
where=${1:-mouth}
rest=${2:-}
export XDG_DATA_HOME="$(mktemp -d /tmp/shared.XXXXXXXX)"
export MESA_SHADER_CAPTURE_PATH="${KEEP:-$XDG_DATA_HOME/programs}" MESA_SHADER_CACHE_DISABLE=true
mkdir -p "$MESA_SHADER_CAPTURE_PATH"
echo "$where $rest"
timeout 170 xvfb-run -a -s "-screen 0 640x360x24" godot --audio-driver Dummy --rendering-driver opengl3 --resolution 160x90 \
	-s ../tools/firsts.gd -- "$where" $rest 2>&1 | grep -a "^  \|ERROR"
rm -rf "$XDG_DATA_HOME"
