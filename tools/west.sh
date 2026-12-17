#!/bin/sh
# Draws missing tiles of the west region and the grey building blocks.
# See tools/west/generate.gd. Never overwrites a tile unless --force is given.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../game"
godot --headless -s "$here/west/generate.gd" -- "$@"
