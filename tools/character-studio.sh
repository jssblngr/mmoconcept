#!/bin/sh
# Open the local review scene without launching the world or connecting to a host.
set -eu
cd "$(dirname "$0")/../game"
exec godot --path . res://character_studio.tscn
