#!/bin/sh
# How far the arms have to be held from the side in each outfit (hands_aside.gd).
#   GODOT=<4.7.2> sh tools/looks/hands_aside.sh [bodies]
cd "$(dirname "$0")/../../game" || exit 1
exec "${GODOT:-godot}" --headless -s ../tools/looks/hands_aside.gd -- "$@"
