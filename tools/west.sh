#!/bin/sh
# Draws missing tiles of the west region and the grey building blocks.
# See tools/west/generate.gd. Never overwrites a tile unless --force is given.
#   sh tools/west.sh --overview   redraws docs/art/west-overview.png only
#   sh tools/west.sh --relief     draws game/world/relief.png (hills and valleys)
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../game"
if [ "${1:-}" = "--overview" ]; then
    godot --headless -s "$here/west/overview.gd"
    exit
fi
if [ "${1:-}" = "--relief" ]; then
    # The lie of the land: see tools/west/relief.gd.
    godot --headless -s "$here/west/relief.gd" -- "$@"
    exit
fi
godot --headless -s "$here/west/generate.gd" -- "$@"
