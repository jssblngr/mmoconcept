#!/bin/sh
# Draws missing tiles of the west region and the grey building blocks.
# See tools/west/generate.gd. Never overwrites a tile unless --force is given.
#   sh tools/west.sh --overview   redraws docs/art/west-overview.png only
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../game"
if [ "${1:-}" = "--overview" ]; then
    godot --headless -s "$here/west/overview.gd"
    exit
fi
godot --headless -s "$here/west/generate.gd" -- "$@"
